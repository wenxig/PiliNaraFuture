import 'dart:async';
import 'dart:convert';

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:pilinarafuture/services/ai_reply/model.dart';
import 'package:pilinarafuture/services/ai_reply/rules.dart';
import 'package:pilinarafuture/services/ai_reply/worker.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/storage.dart';

import 'package:pilinarafuture/utils/storage_key.dart';

export 'rules.dart' show ReplySample, Json;

class ReplyFilter extends ChangeNotifier {
  static final instance = ReplyFilter();
  static const defaults = {
    'enabled': false,
    'baselineEnabled': true,
    'baselineDate': '2026-06-01',
    'followRetention': true,
    'textLowThreshold': 50,
    'textHighThreshold': 73,
    'imageThreshold': 50,
    'logging': true,
  };
  static final supported = ReplyInferenceWorker.supported;
  bool get enabled => supported && config['enabled'] == true;

  final model = ReplyAvatarModel();
  final _worker = ReplyInferenceWorker();
  final _cache = <String, Future<Json>>{};
  final logs = ValueNotifier<List<Json>>([]);
  late Json config = _readConfig();

  late ReplyRules _rules = ReplyRules();
  final _subscriptions = <StreamSubscription<dynamic>>[];
  static const _ruleSettings = {
    SettingBoxKey.banWordForReply,
    SettingBoxKey.replyMinLevel,
    SettingBoxKey.keepUpOwnerReply,
    SettingBoxKey.keepUpTopReply,
    SettingBoxKey.keepUpLikeReply,
    SettingBoxKey.keepUpReplyReply,
    SettingBoxKey.antiGoodsReply,
    SettingBoxKey.blockAtOnlyReply,
    SettingBoxKey.blockReplyAtCount,
    SettingBoxKey.filterIntro,
  };
  ReplyFilter() {
    void refreshRules(dynamic event) {
      _rules = ReplyRules();
      _invalidate();
    }

    _subscriptions.add(
      GStorage.setting
          .watch()
          .where((e) => _ruleSettings.contains(e.key))
          .listen(refreshRules),
    );
    _subscriptions.add(
      GStorage.localCache
          .watch()
          .where(
            (e) => const {
              LocalCacheKey.replyBlockedMids,
              LocalCacheKey.whitelistMids,
              LocalCacheKey.blackMids,
            }.contains(e.key),
          )
          .listen(refreshRules),
    );
    model.installed.addListener(_invalidate);
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    model.installed.removeListener(_invalidate);
    super.dispose();
  }

  static bool validDate(Object? value) {
    if (value is! String || value.length != 10) return false;
    final date = DateTime.tryParse(value);
    return date != null &&
        date.year >= 1900 &&
        date.year <= 9999 &&
        date.toIso8601String().split('T').first == value;
  }

  Json _readConfig() {
    final saved = GStorage.setting.get('aiReplyFilter');
    final cfg = Map<String, dynamic>.of(defaults);
    if (saved is Map) {
      for (final key in defaults.keys) {
        final v = saved[key];
        if (defaults[key] is int && v is int && v >= 0 && v <= 100 ||
            defaults[key] is bool && v is bool ||
            key == 'baselineDate' && validDate(v)) {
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

  int? get _baseline => enabled && config['baselineEnabled'] == true
      ? DateTime.parse(config['baselineDate'] as String)
                .millisecondsSinceEpoch ~/
            1000
      : null;

  Future<void> prune<T>(
    List<T> rows,
    ReplySample Function(T) sample, {
    String? intro,
    void Function(T)? onRemoved,
  }) => Future.microtask(() {
    final baseline = _baseline;
    rows.removeWhere((row) {
      final remove =
          _rules
              .match(sample(row), baseline: baseline, intro: intro)
              ?.filtered ==
          true;
      if (remove) onRemoved?.call(row);
      return remove;
    });
  });

  Future<Json> evaluate(
    ReplySample sample, {
    bool manual = false,
    String? intro,
  }) {
    final snapshot = {
      ...config,
      'modelVersion': ReplyAvatarModel.version,
      'avatarInstalled': model.installed.value,
    };
    final baseline = _baseline;
    final rules = _rules;
    if (manual) {
      return _infer(sample, snapshot, manual: true);
    }
    final key = jsonEncode([sample, intro]);
    final cached = _cache[key];
    if (cached != null) return cached;
    if (_cache.length >= 512) _cache.remove(_cache.keys.first);
    final pending = Future.microtask(
      () => _evaluate(sample, snapshot, rules, baseline, intro),
    );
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

  Future<Json> _evaluate(
    ReplySample sample,
    Json cfg,
    ReplyRules rules,
    int? baseline,
    String? intro,
  ) async {
    final rule = rules.match(sample, baseline: baseline, intro: intro);
    if (rule != null &&
        (rule.filtered ||
            rule == ReplyRule.baseline ||
            cfg['followRetention'] == true)) {
      return {
        'config': cfg,
        'reason': rule.reason,
        'filtered': rule.filtered,
        'decisions': {
          for (final stage in ['text', 'username', 'image'])
            stage: {'skipped': rule.reason},
        },
        'confidence': null,
      };
    }
    return _infer(sample, cfg);
  }

  Future<Json> _infer(
    ReplySample sample,
    Json cfg, {
    bool manual = false,
  }) async {
    if (!supported || (cfg['enabled'] != true && !manual)) {
      return _disabled(cfg);
    }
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
