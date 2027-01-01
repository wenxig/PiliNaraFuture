import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/features/replies/data/avatar_model.dart';
import 'package:pilinarafuture/features/replies/data/feedback.dart';
import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/services/ai_reply/prediction_queue.dart';
import 'package:pilinarafuture/services/ai_reply/rules.dart';
import 'package:pilinarafuture/services/ai_reply/text_input.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

export 'rules.dart' show ReplySample, Json;

class FilteredReply {
  const FilteredReply(this.sample, this.decision);

  final ReplySample sample;
  final Json decision;
}

typedef _ReviewKey = (ReplySample sample, String? intro);

class ReplyReview {
  ReplyReview._(this._key);
  final _ReviewKey _key;
  final _viewers = <bool Function()>{};
  final progress = ValueNotifier<Json>({});
  late Future<Json> decision;
  bool _done = false;
  bool _pinned = false;

  bool get _abandoned => _viewers.isEmpty && !_pinned;

  bool? _visibility() {
    if (_abandoned) return null;
    return _viewers.any((visible) => visible());
  }

  Future<Json> keep() {
    _pinned = true;
    return decision;
  }
}

class ReplyFilter extends ChangeNotifier {
  static final instance = ReplyFilter();
  static const defaults = ReviewPolicy.defaults;
  static final supported = ReplyInferenceWorker.supported;
  bool get enabled => supported && policy.enabled;
  bool get textEnabled => enabled && policy.stages.contains(ReviewStage.text);

  late final model = ReplyAvatarModel(beforeRemove: _avatarWorker.reset);
  int _modelRevision = 0;
  final _worker = ReplyInferenceWorker();
  final _avatarWorker = ReplyInferenceWorker();
  final _fast = PredictionQueue();
  final _avatars = PredictionQueue();
  final _cache = <_ReviewKey, ReplyReview>{};
  final logs = ValueNotifier<List<Json>>([]);
  // Includes pagination-time rules as well as AI decisions; independent of
  // whether the user opted into the AI processing log.
  final filteredChanges = ValueNotifier<int>(0);
  final _hidden = <(String, String), FilteredReply>{};
  final _acquitted = <(String, String)>{};
  final _acquitting = <(String, String), Future<void>>{};
  bool _disposed = false;
  int _revision = 0;

  static (String, String) commentKey(Json comment) =>
      (comment['oid']?.toString() ?? '', comment['rpid']?.toString() ?? '');

  static (String, String) _key(ReplySample sample) => (sample.oid, sample.id);

  bool isAcquitted((String, String) key) => _acquitted.contains(key);

  bool canAcquit(Json comment, Json decision) {
    final key = commentKey(comment);
    return decision['origin'] == 'ai' &&
        decision['filtered'] == true &&
        ReplyFeedback.validIdentity(key) &&
        !isAcquitted(key);
  }

  List<FilteredReply> filteredFor(
    String oid, {
    int? replyType,
    String? rootId,
  }) => _hidden.values.toList().reversed.where((record) {
    final sample = record.sample;
    return sample.oid == oid &&
        (replyType == null ||
            sample.replyType == null ||
            sample.replyType == 0 ||
            sample.replyType == replyType) &&
        (rootId == null || sample.rootId == rootId || sample.id == rootId);
  }).toList();

  void _remember(ReplySample sample, Json decision) {
    final key = _key(sample);
    if (!ReplyFeedback.validIdentity(key)) return;
    if (decision['filtered'] == true &&
        !(decision['origin'] == 'ai' && isAcquitted(key))) {
      final previous = _hidden[key];
      if (previous != null &&
          previous.decision['reason'] == decision['reason'] &&
          previous.decision['origin'] == decision['origin'] &&
          previous.sample.text == sample.text) {
        return;
      }
      _hidden.remove(key);
      if (_hidden.length >= 1000) _hidden.remove(_hidden.keys.first);
      _hidden[key] = FilteredReply(sample, decision);
    } else if (_hidden.remove(key) == null) {
      return;
    }
    filteredChanges.value++;
  }

  Future<void> acquit(Json comment, Json decision) {
    if (!canAcquit(comment, decision)) return Future.value();
    final key = commentKey(comment);
    return _acquitting.putIfAbsent(key, () async {
      try {
        final verdict = Map<String, dynamic>.of(decision)
          ..remove('comment')
          ..remove('rpid');
        await ReplyFeedback.acquit(key, comment, verdict);
        _acquitted.add(key);
        if (_disposed) return;
        if (_hidden[key]?.decision['origin'] == 'ai') {
          _hidden.remove(key);
          filteredChanges.value++;
        }
        notifyListeners();
        // Keep the original verdict/reason but refresh the log's status.
        logs.value = List.of(logs.value);
      } finally {
        _acquitting.remove(key);
      }
    });
  }

  late ReviewPolicy _policy = ReviewPolicy.read(prefs.stored(K.aiReplyFilter));
  ReviewPolicy get policy => _policy;
  Json get config => policy.values;

  late ReplyRules _rules = ReplyRules();
  final _subscriptions = <StreamSubscription<dynamic>>[];
  static const _ruleSettings = {
    SettingBoxKey.banWordForReply,
    SettingBoxKey.banWordForReplyUpName,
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
      prefs.changes.where(_ruleSettings.contains).listen(refreshRules),
    );
    _subscriptions.add(
      localBoxes.localCache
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
    _subscriptions.add(
      prefs.watchStored(K.aiReplyFilter).listen((value) {
        _apply(ReviewPolicy.read(value));
      }),
    );
    model.installed.addListener(_modelChanged);
  }

  @override
  void dispose() {
    _disposed = true;
    _fast.close();
    _avatars.close();
    unawaited(_worker.close());
    unawaited(_avatarWorker.close());
    filteredChanges.dispose();
    logs.dispose();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    model.installed.removeListener(_modelChanged);
    model.dispose();
    super.dispose();
  }

  Future<void> selectPreset(String key) async {
    final preset = ReviewPreset.fromKey(key);
    if (preset != null) await _save(policy.select(preset));
  }

  Future<void> reorderCustomRules(List<ReviewStage> rules) => update({
    'preset': ReviewPreset.custom.key,
    'customRules': rules.map((e) => e.name).toList(),
  });

  Future<void> update(Json changes) => _save(policy.change(changes));

  void _apply(ReviewPolicy next) {
    if (_disposed || policy.sameSettings(next)) return;
    _policy = next;
    _invalidate();
  }

  Future<void> _save(ReviewPolicy next) async {
    final save = prefs.write(K.aiReplyFilter.to(next.values));
    _apply(next);
    try {
      await save;
    } catch (_) {
      _apply(ReviewPolicy.read(prefs.stored(K.aiReplyFilter)));
      rethrow;
    }
  }

  void _modelChanged() {
    _modelRevision++;
    _avatars.clearAvatars();
    _invalidate();
  }

  void _invalidate() {
    _revision++;
    _cache.clear();
    final oldSize = _hidden.length;
    _hidden.removeWhere((_, record) => record.decision['origin'] == 'ai');
    if (_hidden.length != oldSize) filteredChanges.value++;
    notifyListeners();
  }

  Future<void> prune<T>(
    List<T> rows,
    ReplySample Function(T) sample, {
    String? intro,
    void Function(T)? onRemoved,
  }) => Future.microtask(() {
    rows.removeWhere((row) {
      final comment = sample(row);
      final rule = _rules.match(comment, intro: intro);
      if (rule == null || !rule.filtered) {
        if (_hidden[_key(comment)]?.decision['origin'] == 'rule') {
          _remember(comment, const {'filtered': false});
        }
        return false;
      }
      _remember(comment, {
        'origin': 'rule',
        'filtered': true,
        'reason': rule.reason,
      });
      onRemoved?.call(row);
      return true;
    });
  });

  // Callers outside the list (tests, manual checks and feedback) need the
  // final verdict even if the corresponding row scrolls out of view.
  Future<Json> evaluate(
    ReplySample sample, {
    bool manual = false,
    String? intro,
  }) => _review(sample, intro, manual: manual).keep().then(
    (result) => result['origin'] == 'ai' && isAcquitted(_key(sample))
        ? {...result, 'filtered': false, 'acquitted': true}
        : result,
  );

  ReplyReview watch(
    ReplySample sample,
    bool Function() visible, {
    String? intro,
  }) {
    final review = _review(sample, intro);
    review._viewers.add(visible);
    return review;
  }

  bool _cleanupScheduled = false;

  void release(ReplyReview review, bool Function() visible) {
    review._viewers.remove(visible);
    if (!review._done && review._abandoned) {
      if (identical(_cache[review._key], review)) _cache.remove(review._key);
      if (_cleanupScheduled) return;
      _cleanupScheduled = true;
      scheduleMicrotask(_discardUnused);
    }
  }

  void _discardUnused() {
    _cleanupScheduled = false;
    _fast.discardUnused();
    _avatars.discardUnused();
  }

  ReplyReview _review(
    ReplySample sample,
    String? intro, {
    bool manual = false,
  }) {
    final key = (sample, intro);
    final cached = _cache[key];
    if (!manual) {
      if (cached != null) {
        appPerformance.recordCache(.replyReview, cached._done ? .hit : .shared);
        return cached;
      }
      appPerformance.recordCache(.replyReview, .miss);
    }
    final revision = _revision;
    final policy = this.policy;
    final avatarRevision = _modelRevision;
    final snapshot = {
      ...policy.values,
      'modelVersion': ReplyAvatarModel.version,
      'avatarInstalled': model.installed.value,
    };
    final baseline = supported ? policy.baseline : null;
    final rules = _rules;
    final review = ReplyReview._(key);
    if (!manual) {
      if (_cache.length >= 512) _cache.remove(_cache.keys.first);
      _cache[key] = review;
    }
    review.decision = Future.microtask(() async {
      try {
        var rule = manual ? null : rules.match(sample, intro: intro);
        final time = sample.ctime;
        // 时间基线只跳过自动推理，不覆盖常规屏蔽规则。
        if (!manual &&
            rule?.filtered != true &&
            baseline != null &&
            time != null &&
            time > 0 &&
            time < baseline) {
          rule = ReplyRule.baseline;
        }
        final verdict = await appPerformance.measure(
          Operation.commentFilter,
          () => _infer(
            sample,
            policy,
            snapshot,
            review,
            rule,
            manual,
            avatarRevision,
          ),
        );
        final sampleKey = _key(sample);
        if (verdict['origin'] == 'ai' && !isAcquitted(sampleKey)) {
          // A storage read failure must not make review processing fail.
          try {
            if (await ReplyFeedback.isAcquitted(sampleKey)) {
              _acquitted.add(sampleKey);
            }
          } catch (_) {}
        }
        final restored = verdict['origin'] == 'ai' && isAcquitted(sampleKey);
        final result = restored
            ? {...verdict, 'filtered': false, 'acquitted': true}
            : verdict;
        if (!_disposed && !review._abandoned) {
          if (!manual && revision == _revision) _remember(sample, result);
          if (verdict['origin'] == 'ai' &&
              policy.logging &&
              this.policy.logging) {
            logs.value = [
              {'rpid': sample.id, 'comment': sample.toJson(), ...verdict},
              ...logs.value.take(99),
            ];
          }
        }
        review
          .._done = true
          ..decision = SynchronousFuture(result)
          ..progress.value = result;
        return result;
      } catch (_) {
        if (identical(_cache[key], review)) _cache.remove(key);
        review.progress.value = {...review.progress.value, 'error': true};
        rethrow;
      }
    });
    return review;
  }

  Future<Json> _infer(
    ReplySample sample,
    ReviewPolicy policy,
    Json cfg,
    ReplyReview review,
    ReplyRule? rule,
    bool manual,
    int avatarRevision,
  ) async {
    final decisions = <String, Json>{};
    double? confidence;
    final visible = review._visibility;
    final enabled = supported && (policy.enabled || manual);
    final plan = policy.stages;
    late final textInput = prepareAiReplyText(sample.text, sample.mentions);

    void publish(String stage, Json decision) {
      decisions[stage] = decision;
      review.progress.value = {
        'confidence': confidence,
        'decisions': Map.of(decisions),
      };
    }

    void publishText(Json result) {
      confidence = _confidence(result);
      if (confidence != null) result['confidence'] = confidence;
      publish('text', result);
    }

    Future<void> checkText() async {
      publishText(
        await _fast.predict(
          .text,
          visible,
          () => _worker.predict(text: textInput),
        ),
      );
    }

    Future<bool> checkSender() async {
      if (sample.username.trim().isEmpty) {
        publish('username', {'skipped': '用户名为空'});
        await checkText();
        return false;
      }
      final results = await _fast.sender(
        visible,
        (pending) => _worker.predict(
          username: pending.contains(ReviewStage.username)
              ? sample.username
              : null,
          text: pending.contains(ReviewStage.text) ? textInput : null,
        ),
      );
      final name = results['username']!;
      decisions['username'] = name;
      publishText(results['text']!);
      return name['label'] == 'avatar_match';
    }

    Future<bool> checkUsername() async {
      final result = sample.username.trim().isEmpty
          ? <String, dynamic>{'skipped': '用户名为空'}
          : await _fast.predict(
              .username,
              visible,
              () => _worker.predict(username: sample.username),
            );
      publish('username', result);
      return result['label'] == 'avatar_match';
    }

    Future<double?> checkImage() async {
      final result = await _predictImage(sample, cfg, visible, avatarRevision);
      final probability = result['present'];
      double? score;
      if (probability is num && probability.isFinite) {
        score = probability.clamp(0, 1).toDouble() * 100;
        result['confidence'] = score;
      }
      publish('image', result);
      return score;
    }

    const stages = ['text', 'username', 'image'];
    if (rule != null &&
        (rule.filtered ||
            rule == ReplyRule.baseline ||
            policy.followRetention)) {
      for (final stage in stages) {
        decisions[stage] = {'skipped': rule.reason};
      }
      if (!rule.filtered &&
          rule != ReplyRule.baseline &&
          enabled &&
          plan.contains(ReviewStage.text) &&
          textInput.trim().isNotEmpty) {
        await checkText();
      }
      return {
        'config': cfg,
        'origin': 'rule',
        'reason': rule.reason,
        'filtered': rule.filtered,
        'retained': !rule.filtered,
        'decisions': decisions,
        'confidence': confidence,
      };
    }
    if (!enabled) {
      return {
        'config': cfg,
        'decisions': {
          for (final stage in stages)
            stage: {'skipped': supported ? '过滤未启用' : '设备架构不支持'},
        },
        'confidence': null,
        'filtered': false,
      };
    }

    final preset = policy.preset;
    var filtered = false;
    var reason = '评论正文为空';
    if (textInput.trim().isEmpty) {
      decisions['text'] = {'skipped': reason};
    } else {
      // If the avatar takes precedence, compute text concurrently for the
      // label, but only apply its threshold at the configured position.
      Future<void>? text;
      Future<void> startText() => text ??= checkText();
      final senderFirst = preset == ReviewPreset.senderFirst;
      if (senderFirst) {
        final name = checkSender();
        final image = checkImage();
        final nameMatched = await name;
        final score = await image;
        filtered = score != null && score > (nameMatched ? 50 : 70);
        if (filtered) reason = '发送者模型判定匹配';
      }
      for (final stage in plan) {
        if (filtered || review._abandoned) break;
        if (senderFirst && stage != ReviewStage.text) continue;
        if (stage == ReviewStage.text) {
          if (!senderFirst) await startText();
          final score = confidence;
          filtered = score != null && score > policy.high;
          reason = filtered ? '正文置信度超过过滤阈值' : '正文置信度未超过过滤阈值';
          if (filtered) {
            for (final key in ['username', 'image']) {
              decisions.putIfAbsent(key, () => {'skipped': '正文置信度已超过直接过滤阈值'});
            }
          }
          if (preset == ReviewPreset.textFirst &&
              score != null &&
              score <= policy.low) {
            break;
          }
        } else if (stage == ReviewStage.username) {
          filtered = await checkUsername();
          reason = filtered ? '用户名模型判定匹配' : '用户名模型未判定匹配';
        } else {
          if (plan.contains(ReviewStage.text)) unawaited(startText());
          final score = await checkImage();
          if (score != null) {
            filtered = score > policy.image;
            reason = filtered ? '头像置信度超过过滤阈值' : '头像置信度未超过过滤阈值';
          }
        }
      }
      if (text != null) await text;
    }
    for (final stage in stages) {
      decisions.putIfAbsent(stage, () => {'skipped': '规则未运行'});
    }
    return {
      'origin': 'ai',
      'time': DateTime.now().toUtc().toIso8601String(),
      'config': cfg,
      'decisions': decisions,
      'confidence': confidence,
      'reason': reason,
      'filtered': policy.enabled && filtered,
    };
  }

  double? _confidence(Json decision) {
    final score = decision['score'];
    final threshold = decision['threshold'];
    if (score is! num ||
        threshold is! num ||
        !score.isFinite ||
        !threshold.isFinite) {
      return null;
    }
    return textConfidence(score.toDouble(), threshold.toDouble());
  }

  static double textConfidence(double score, double modelThreshold) {
    final margin = score - modelThreshold;
    if (margin >= 0) {
      return 100 / (1 + math.exp(-margin));
    }
    final odds = math.exp(margin);
    return 100 * odds / (1 + odds);
  }

  Future<Json> _predictImage(
    ReplySample sample,
    Json cfg,
    Visibility visible,
    int avatarRevision,
  ) async {
    bool current() =>
        !_disposed && _modelRevision == avatarRevision && model.installed.value;
    if (sample.avatar.trim().isEmpty) return {'skipped': '头像为空'};
    if (cfg['avatarInstalled'] != true || !current()) {
      return {'skipped': '未下载头像模型'};
    }
    final url = sample.avatar.http2https;
    final oid = sample.oid;
    return _avatars.predict(
      .image,
      () => current() ? visible() : null,
      () async {
        final file = await appPerformance.measure(
          Operation.commentImageLoad,
          () => CacheManager.manager
              .getSingleFile(url)
              .timeout(const Duration(seconds: 10)),
        );
        if (!current()) {
          return {
            'image': {'skipped': '未下载头像模型'},
          };
        }
        return appPerformance.measure(
          Operation.commentImageModel,
          () => _avatarWorker.predict(
            avatar: file.path,
            encoder: model.file.path,
          ),
          classify: (output) => PredictionQueue.valid(.image, output['image'])
              ? .success
              : .failed,
        );
      },
      avatar: oid.isEmpty || oid == 'null' || oid == '0' ? null : (oid, url),
    );
  }
}
