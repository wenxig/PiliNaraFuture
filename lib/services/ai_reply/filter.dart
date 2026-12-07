import 'dart:convert';
import 'dart:ffi' show Abi;

import 'package:flutter/foundation.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/models_new/reply/reply.dart';
import 'package:pilinarafuture/models_new/reply/picture.dart';
import 'package:pilinarafuture/services/ai_reply/model.dart';
import 'package:pilinarafuture/services/ai_reply/worker.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/storage.dart';

typedef Json = Map<String, dynamic>;

class ReplySample {
  final String id, oid, uid, username, avatar, text;
  final List<String> pictures;
  const ReplySample(
    this.id,
    this.oid,
    this.uid,
    this.username,
    this.avatar,
    this.text,
    this.pictures,
  );
  factory ReplySample.grpc(ReplyInfo r) => ReplySample(
    '${r.id}',
    '${r.oid}',
    '${r.mid}',
    r.member.name,
    r.member.face,
    r.content.message,
    [for (final p in r.content.pictures) p.imgSrc],
  );
  factory ReplySample.http(ReplyItemModel r) => ReplySample(
    r.rpidStr ?? '${r.rpid}',
    r.oidStr ?? '${r.oid}',
    r.midStr ?? '${r.mid}',
    r.member?.uname ?? '',
    r.member?.avatar ?? '',
    r.content?.message ?? '',
    [
      for (final p in r.content?.pictures ?? const <ReplyPicture>[]) ?p.imgSrc,
    ],
  );
  Json toJson() => {
    'rpid': id,
    'oid': oid,
    'mid': uid,
    'username': username,
    'avatar': avatar,
    'text': text,
    'pictures': pictures,
  };
}

class ReplyFilter extends ChangeNotifier {
  static final instance = ReplyFilter();
  static const defaults = {
    'enabled': false,
    'threshold': 75,
    'text': 75,
    'username': 15,
    'image': 10,
    'logging': true,
    'normalize': false,
  };
  static final supported = const {
    Abi.androidArm64,
    Abi.androidX64,
    Abi.iosArm64,
    Abi.iosX64,
    Abi.macosArm64,
    Abi.macosX64,
    Abi.linuxArm64,
    Abi.linuxX64,
    Abi.windowsX64,
  }.contains(Abi.current());
  bool get enabled => supported && config['enabled'] == true;

  final model = ReplyAvatarModel();
  final _worker = ReplyInferenceWorker();
  final _cache = <String, Future<Json>>{};
  final logs = ValueNotifier<List<Json>>([]);
  late Json config = _readConfig();

  ReplyFilter() {
    model.installed.addListener(_invalidate);
  }

  Json _readConfig() {
    final saved = GStorage.setting.get('aiReplyFilter');
    final cfg = Map<String, dynamic>.of(defaults);
    if (saved is Map) {
      for (final key in defaults.keys) {
        final v = saved[key];
        if (defaults[key] is int && v is int && v >= 0 && v <= 100 ||
            defaults[key] is bool && v is bool) {
          cfg[key] = v;
        }
      }
    }
    if (cfg['text'] + cfg['username'] + cfg['image'] != 100) {
      for (final key in ['text', 'username', 'image']) {
        cfg[key] = defaults[key];
      }
    }
    return cfg;
  }

  Future<void> update(Json changes) async {
    final next = {...config, ...changes};
    final save = GStorage.setting.put('aiReplyFilter', next);
    config = next;
    _invalidate();
    await save;
  }

  void _invalidate() {
    _cache.clear();
    notifyListeners();
  }

  Future<Json> evaluate(ReplySample sample, {bool manual = false}) {
    final snapshot = {
      ...config,
      'modelVersion': ReplyAvatarModel.version,
      'avatarInstalled': model.installed.value,
    };
    if (!supported || (!enabled && !manual)) {
      return Future.value(_disabled(snapshot));
    }
    if (manual && !enabled) return _evaluate(sample, snapshot);
    final key = jsonEncode(sample);
    final cached = _cache[key];
    if (cached != null) return cached;
    if (_cache.length >= 512) _cache.remove(_cache.keys.first);
    final pending = _evaluate(sample, snapshot);
    _cache[key] = pending;
    pending.then(
      (result) {
        // A remounted row can apply a known decision on its first frame.
        if (identical(_cache[key], pending)) {
          _cache[key] = SynchronousFuture(result);
        }
      },
      onError: (Object error) {
        if (identical(_cache[key], pending)) _cache.remove(key);
      },
    );
    return pending;
  }

  static Json _disabled(Json snapshot) => {
    'config': snapshot,
    'decisions': {
      for (final key in ['text', 'username', 'image'])
        key: {'skipped': supported ? '过滤未启用' : '设备架构不支持'},
    },
    'score': null,
    'filtered': false,
  };

  Future<Json> _evaluate(ReplySample sample, Json cfg) async {
    final decisions = <String, Json>{};
    String? input(String key, String value) {
      if (cfg[key] == 0 || value.trim().isEmpty) {
        decisions[key] = {'skipped': cfg[key] == 0 ? '权重为零' : '缺少输入'};
        return null;
      }
      return value;
    }

    final text = input('text', sample.text);
    final name = input('username', sample.username);
    final avatar = input('image', sample.avatar);
    String? path;
    if (avatar != null) {
      if (cfg['avatarInstalled'] == true) {
        try {
          path =
              (await CacheManager.manager
                      .getSingleFile(avatar.http2https)
                      .timeout(const Duration(seconds: 10)))
                  .path;
        } catch (e) {
          decisions['image'] = {'error': e.toString()};
        }
      } else {
        decisions['image'] = {'skipped': '未下载头像模型'};
      }
    }
    try {
      decisions.addAll(
        await _worker.predict(
          text: text,
          username: name,
          avatar: path,
          encoder: model.file.path,
        ),
      );
    } catch (e) {
      for (final key in ['text', 'username', 'image']) {
        decisions.putIfAbsent(key, () => {'error': e.toString()});
      }
    }
    final score = weightedScore(decisions, cfg);
    final result = {
      'time': DateTime.now().toUtc().toIso8601String(),
      'config': cfg,
      'decisions': decisions,
      'score': score,
      'filtered':
          cfg['enabled'] == true && score != null && score >= cfg['threshold'],
    };
    if (cfg['logging'] == true && config['logging'] == true) {
      logs.value = [
        {'rpid': sample.id, ...result},
        ...logs.value.take(99),
      ];
    }
    return result;
  }

  static double? weightedScore(Decisions decisions, Json cfg) {
    final votes = {
      if (decisions['text']?['likeDeepSeek'] case final bool match)
        'text': match ? 1.0 : 0.0,
      if (decisions['username']?['label'] case final String label)
        'username': label == 'avatar_match' ? 1.0 : 0.0,
      if (decisions['image']?['present'] case final num p)
        'image': p.clamp(0, 1).toDouble(),
    };
    var weighted = 0.0;
    var weight = 0;
    for (final entry in votes.entries) {
      final w = cfg[entry.key] as int;
      weighted += entry.value * w;
      weight += w;
    }
    if (weight == 0) return null;
    return cfg['normalize'] == true ? weighted * 100 / weight : weighted;
  }
}
