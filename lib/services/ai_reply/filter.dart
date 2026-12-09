import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:math' as math;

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
    'textLowThreshold': 50,
    'textHighThreshold': 73,
    'imageThreshold': 50,
    'logging': true,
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
    if (cfg['textLowThreshold'] >= cfg['textHighThreshold']) {
      cfg['textLowThreshold'] = defaults['textLowThreshold'];
      cfg['textHighThreshold'] = defaults['textHighThreshold'];
    }
    return cfg;
  }

  Future<void> update(Json changes) async {
    final next = {...config, ...changes};
    if (next['textLowThreshold'] >= next['textHighThreshold']) {
      next['textLowThreshold'] = defaults['textLowThreshold'];
      next['textHighThreshold'] = defaults['textHighThreshold'];
    }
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
    'confidence': null,
    'filtered': false,
  };

  Future<Json> _evaluate(ReplySample sample, Json cfg) async {
    final decisions = <String, Json>{};
    var filtered = false;
    String reason = '正文置信度不高，保留评论';
    double? confidence;

    if (sample.text.trim().isEmpty) {
      decisions['text'] = {'skipped': '评论正文为空'};
      decisions['username'] = {'skipped': '正文置信度未达到复核范围'};
      decisions['image'] = {'skipped': '正文置信度未达到复核范围'};
    } else {
      final textDecision = await _predict(
        'text',
        () => _worker.predict(text: sample.text),
      );
      decisions['text'] = textDecision;
      final score = textDecision['score'];
      final modelThreshold = textDecision['threshold'];
      if (score is num &&
          modelThreshold is num &&
          score.isFinite &&
          modelThreshold.isFinite) {
        confidence = textConfidence(
          score.toDouble(),
          modelThreshold.toDouble(),
        );
        textDecision['confidence'] = confidence;
      }

      if (confidence == null) {
        decisions['username'] = {'skipped': '正文模型未返回有效置信度'};
        decisions['image'] = {'skipped': '正文模型未返回有效置信度'};
        reason = '正文模型未返回有效结果，保留评论';
      } else if (confidence > cfg['textHighThreshold']) {
        filtered = true;
        reason = '正文置信度超过直接过滤阈值';
        decisions['username'] = {'skipped': '正文置信度已超过直接过滤阈值'};
        decisions['image'] = {'skipped': '正文置信度已超过直接过滤阈值'};
      } else if (confidence == cfg['textHighThreshold']) {
        reason = '正文置信度等于直接过滤阈值，保留评论';
        decisions['username'] = {'skipped': reason};
        decisions['image'] = {'skipped': reason};
      } else if (confidence <= cfg['textLowThreshold']) {
        decisions['username'] = {'skipped': '正文置信度未超过复核阈值'};
        decisions['image'] = {'skipped': '正文置信度未超过复核阈值'};
      } else {
        final usernameDecision = sample.username.trim().isEmpty
            ? <String, dynamic>{'skipped': '用户名为空'}
            : await _predict(
                'username',
                () => _worker.predict(username: sample.username),
              );
        decisions['username'] = usernameDecision;
        if (usernameDecision['label'] == 'avatar_match') {
          filtered = true;
          reason = '用户名模型判定匹配';
          decisions['image'] = {'skipped': '用户名模型已判定匹配'};
        } else {
          final imageDecision = await _predictImage(sample, cfg);
          decisions['image'] = imageDecision;
          final probability = imageDecision['present'];
          if (probability is num && probability.isFinite) {
            final imageConfidence = probability.clamp(0, 1).toDouble() * 100;
            imageDecision['confidence'] = imageConfidence;
            filtered = imageConfidence > cfg['imageThreshold'];
            reason = filtered ? '头像置信度超过过滤阈值' : '头像置信度未超过过滤阈值';
          } else {
            reason = '头像模型未返回有效结果，保留评论';
          }
        }
      }
    }
    final result = {
      'time': DateTime.now().toUtc().toIso8601String(),
      'config': cfg,
      'decisions': decisions,
      'confidence': confidence,
      'reason': reason,
      'filtered': cfg['enabled'] == true && filtered,
    };
    if (cfg['logging'] == true && config['logging'] == true) {
      logs.value = [
        {'rpid': sample.id, 'comment': sample.toJson(), ...result},
        ...logs.value.take(99),
      ];
    }
    return result;
  }

  static double textConfidence(double score, double modelThreshold) {
    final margin = score - modelThreshold;
    if (margin >= 0) {
      return 100 / (1 + math.exp(-margin));
    }
    final odds = math.exp(margin);
    return 100 * odds / (1 + odds);
  }

  Future<Json> _predict(
    String key,
    Future<Decisions> Function() inference,
  ) async {
    try {
      final prediction = (await inference())[key];
      return prediction == null
          ? {'error': '模型未返回结果'}
          : Map<String, dynamic>.of(prediction);
    } catch (error) {
      return {'error': error.toString()};
    }
  }

  Future<Json> _predictImage(ReplySample sample, Json cfg) async {
    if (sample.avatar.trim().isEmpty) return {'skipped': '头像为空'};
    if (cfg['avatarInstalled'] != true) return {'skipped': '未下载头像模型'};
    try {
      final file = await CacheManager.manager
          .getSingleFile(sample.avatar.http2https)
          .timeout(const Duration(seconds: 10));
      return await _predict(
        'image',
        () => _worker.predict(avatar: file.path, encoder: model.file.path),
      );
    } catch (error) {
      return {'error': error.toString()};
    }
  }
}
