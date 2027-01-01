import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/features/replies/application/inference.dart';
import 'package:pilinarafuture/features/replies/application/review.dart';
import 'package:pilinarafuture/features/replies/data/avatar_model.dart';
import 'package:pilinarafuture/features/replies/data/feedback.dart';
import 'package:pilinarafuture/features/replies/data/review_preferences.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/features/replies/domain/rules.dart';
import 'package:pilinarafuture/observability/performance.dart';

export 'package:pilinarafuture/models_new/reply/sample.dart'
    show ReplySample, Json;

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
  static ReplyFilter? _shared;
  static ReplyFilter get instance => _shared ??= ReplyFilter();

  // An account change or exit must not instantiate idle models.
  static void accountChanged() => _shared?._resetSession();
  static Future<void> shutdown() => _shared?.close() ?? Future<void>.value();

  static const defaults = ReviewPolicy.defaults;
  static final supported = ReplyInference.supported;
  bool get enabled => supported && policy.enabled;
  bool get textEnabled => enabled && policy.stages.contains(ReviewStage.text);

  final _inference = ReplyInference();
  ReplyAvatarModel get model => _inference.model;
  final _cache = <_ReviewKey, ReplyReview>{};
  final logs = ValueNotifier<List<Json>>([]);
  // Includes pagination-time rules as well as AI decisions; independent of
  // whether the user opted into the AI processing log.
  final filteredChanges = ValueNotifier<int>(0);
  final _hidden = <(String, String), FilteredReply>{};
  final _acquitted = <(String, String)>{};
  final _acquitting = <(String, String), Future<void>>{};
  final _reads = <Future<bool>>{};
  bool _disposed = false;
  late final Future<void> _closing;
  int _session = 0;
  int _revision = 0;

  static (String, String) commentKey(Json comment) =>
      (comment['oid']?.toString() ?? '', comment['rpid']?.toString() ?? '');

  static (String, String) _key(ReplySample sample) => (sample.oid, sample.id);

  bool isAcquitted((String, String) key) => _acquitted.contains(key);

  bool canAcquit(Json comment, Json decision) {
    final key = commentKey(comment);
    return !_disposed &&
        decision['origin'] == 'ai' &&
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
    final session = _session;
    return _acquitting.putIfAbsent(key, () async {
      try {
        final verdict = Map<String, dynamic>.of(decision)
          ..remove('comment')
          ..remove('rpid');
        await ReplyFeedback.acquit(key, comment, verdict);
        if (_disposed || _session != session) return;
        _acquitted.add(key);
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

  late ReviewPolicy _policy = reviewPreferences.policy;
  ReviewPolicy get policy => _policy;
  Json get config => policy.values;

  ReplyRules? _currentRules;
  ReplyRules get _rules => _currentRules ??= reviewPreferences.rules();
  late final void Function() _stopWatching;
  ReplyFilter() {
    _stopWatching = reviewPreferences.watch(
      rulesChanged: () {
        _currentRules = null;
        _invalidate();
      },
      policyChanged: () => _apply(reviewPreferences.policy),
    );
    model.installed.addListener(_modelChanged);
  }

  void _resetSession() {
    _session++;
    _currentRules = null;
    _acquitted.clear();
    _inference
      ..modelChanged()
      ..discardUnused();
    logs.value = [];
    _invalidate(clearRules: true);
  }

  Future<void> close() {
    if (!_disposed) dispose();
    return _closing;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (identical(_shared, this)) _shared = null;
    _cache.clear();
    _hidden.clear();
    _acquitted.clear();
    model.installed.removeListener(_modelChanged);
    _closing = Future.wait<void>([
      _inference.close(),
      ..._acquitting.values,
      for (final read in _reads)
        read.then<void>((_) {}, onError: (Object _) {}),
    ]);
    filteredChanges.dispose();
    logs.dispose();
    _stopWatching();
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
    final save = reviewPreferences.write(next);
    _apply(next);
    try {
      await save;
    } catch (_) {
      _apply(reviewPreferences.policy);
      rethrow;
    }
  }

  void _modelChanged() {
    _inference.modelChanged();
    _invalidate();
  }

  void _invalidate({bool clearRules = false}) {
    _revision++;
    _cache.clear();
    final oldSize = _hidden.length;
    if (clearRules) {
      _hidden.clear();
    } else {
      _hidden.removeWhere((_, record) => record.decision['origin'] == 'ai');
    }
    if (_hidden.length != oldSize) filteredChanges.value++;
    notifyListeners();
  }

  // The transport already yielded. Keep the local pass atomic with respect
  // to account changes, including the removed-row log used by reply trees.
  void prune<T>(
    List<T> rows,
    ReplySample Function(T) sample, {
    String? intro,
    void Function(T)? onRemoved,
  }) {
    if (_disposed) return;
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
  }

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
    _inference.discardUnused();
  }

  ReplyReview _review(
    ReplySample sample,
    String? intro, {
    bool manual = false,
  }) {
    final key = (sample, intro);
    const cancelled = <String, dynamic>{'filtered': false, 'cancelled': true};
    if (_disposed) {
      return ReplyReview._(key)
        .._done = true
        ..decision = SynchronousFuture(cancelled);
    }
    final cached = _cache[key];
    if (!manual) {
      if (cached != null) {
        appPerformance.recordCache(.replyReview, cached._done ? .hit : .shared);
        return cached;
      }
      appPerformance.recordCache(.replyReview, .miss);
    }
    final session = _session;
    bool current() => !_disposed && _session == session;
    final revision = _revision;
    final policy = this.policy;
    final models = _inference.models;
    final rules = _rules;
    final review = ReplyReview._(key);
    if (!manual) {
      if (_cache.length >= 512) _cache.remove(_cache.keys.first);
      _cache[key] = review;
    }
    bool active() => current() && !review._abandoned;
    review.decision = Future.microtask(() async {
      if (!active()) return cancelled;
      try {
        final run = ReviewRun(
          sample: sample,
          policy: policy,
          models: models,
          manual: manual,
          visible: () => current() ? review._visibility() : null,
          active: active,
          progress: (value) => review.progress.value = value,
        );
        final verdict = await appPerformance.measure(
          Operation.commentFilter,
          () => run.evaluate(manual ? null : rules.match(sample, intro: intro)),
        );
        if (!active()) return cancelled;
        final sampleKey = _key(sample);
        if (verdict['origin'] == 'ai' && !isAcquitted(sampleKey)) {
          // A storage read failure must not make review processing fail.
          final read = ReplyFeedback.isAcquitted(sampleKey);
          _reads.add(read);
          try {
            if (await read && active()) _acquitted.add(sampleKey);
          } catch (_) {
            // Keep the original result.
          } finally {
            _reads.remove(read);
          }
          if (!active()) return cancelled;
        }
        final restored = verdict['origin'] == 'ai' && isAcquitted(sampleKey);
        final result = restored
            ? {...verdict, 'filtered': false, 'acquitted': true}
            : verdict;
        if (active()) {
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
        if (!active()) return cancelled;
        if (identical(_cache[key], review)) _cache.remove(key);
        review.progress.value = {...review.progress.value, 'error': true};
        rethrow;
      }
    });
    return review;
  }
}
