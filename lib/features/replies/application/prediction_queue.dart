import 'dart:async';

import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/models_new/reply/sample.dart';
import 'package:pilinarafuture/observability/performance.dart';

typedef AvatarKey = (String oid, String url);
typedef PredictStages = Future<Decisions> Function(List<ReviewStage> stages);

// null means the row has gone away. Check again at dispatch, after scrolling.
typedef Visibility = bool? Function();

final class _Job {
  _Job(this.stages, this.run, Visibility owner, {this.avatar})
    : owners = [owner];

  final List<ReviewStage> stages;
  final PredictStages run;
  final AvatarKey? avatar;
  final List<Visibility> owners;
  final result = Completer<Decisions>();
  final wait = appPerformance.begin(.commentQueue);
  final zone = appPerformance.recording ? Zone.current : null;

  bool? get visible {
    bool? priority;
    for (final owner in owners) {
      final current = owner();
      if (current == true) return true;
      priority ??= current;
    }
    return priority;
  }

  void cancel() {
    wait?.end(.cancelled);
    result.complete(_skipped(stages));
  }
}

Decisions _skipped(List<ReviewStage> stages) => {
  for (final stage in stages) stage.name: {'skipped': '评论已离开'},
};

/// One serial queue per isolate. Only successful raw avatar predictions can
/// be reused between different comments, never a threshold-dependent verdict.
final class PredictionQueue {
  final _pending = <_Job>[];
  final _shared = <AvatarKey, _Job>{};
  final _cache = <AvatarKey, Json>{};
  bool _running = false;
  bool _closed = false;

  Future<Json> predict(
    ReviewStage stage,
    Visibility visible,
    Future<Decisions> Function() run, {
    AvatarKey? avatar,
  }) {
    assert(avatar == null || stage == ReviewStage.image);
    if (_closed || visible() == null) return Future.value({'skipped': '评论已离开'});
    Json copy(Decisions output) => Map.of(output[stage.name]!);
    if (avatar != null) {
      final hit = _cache[avatar];
      if (hit != null) {
        appPerformance.recordCache(.replyAvatar, .hit);
        return Future.value(Map.of(hit));
      }
      final shared = _shared[avatar];
      if (shared != null) {
        appPerformance.recordCache(.replyAvatar, .shared);
        shared.owners.add(visible);
        return shared.result.future.then(copy);
      }
      appPerformance.recordCache(.replyAvatar, .miss);
    }
    final job = _Job([stage], (_) => run(), visible, avatar: avatar);
    if (avatar != null) _shared[avatar] = job;
    return _enqueue(job).then(copy);
  }

  /// This preset always needs both signals, even if the image later matches.
  /// A partial failure retries only the missing part, at most once.
  Future<Decisions> sender(Visibility visible, PredictStages run) {
    const stages = [ReviewStage.username, ReviewStage.text];
    if (_closed || visible() == null) return Future.value(_skipped(stages));
    return _enqueue(_Job(stages, run, visible));
  }

  Future<Decisions> _enqueue(_Job job) {
    _pending.add(job);
    if (!_running) unawaited(_drain());
    return job.result.future;
  }

  void clearAvatars() {
    _cache.clear();
    _shared.clear();
  }

  void close() {
    _closed = true;
    clearAvatars();
    for (final job in _pending) {
      job.cancel();
    }
    _pending.clear();
  }

  void _forget(_Job job) {
    final key = job.avatar;
    if (key != null && identical(_shared[key], job)) _shared.remove(key);
  }

  void discardUnused() {
    _pending.removeWhere((job) {
      if (job.visible != null) return false;
      _forget(job);
      job.cancel();
      return true;
    });
  }

  Future<void> _drain() async {
    _running = true;
    try {
      while (_pending.isNotEmpty) {
        final index = _pending.indexWhere((job) => job.visible == true);
        final job = _pending.removeAt(index < 0 ? 0 : index);
        if (job.visible == null) {
          _forget(job);
          job.cancel();
          continue;
        }
        job.wait?.end();
        // Work may have been enqueued by a different review from the one
        // which started this loop. Restore the parent span at dispatch.
        final result = await (job.zone?.run(() => _run(job)) ?? _run(job));
        final key = job.avatar;
        if (key != null && identical(_shared[key], job)) {
          final image = result[ReviewStage.image.name]!;
          final score = image['present'];
          if (image['error'] == null && score is num && score.isFinite) {
            if (_cache.length >= 256) _cache.remove(_cache.keys.first);
            _cache[key] = image;
          }
        }
        _forget(job);
        job.result.complete(result);
      }
    } finally {
      _running = false;
    }
  }

  static bool valid(ReviewStage stage, Json? prediction) {
    if (prediction == null || prediction['error'] != null) return false;
    if (prediction['skipped'] != null) return true;
    bool finite(Object? value) => value is num && value.isFinite;
    return switch (stage) {
      ReviewStage.image => finite(prediction['present']),
      ReviewStage.text =>
        finite(prediction['score']) &&
            (!prediction.containsKey('threshold') ||
                finite(prediction['threshold'])),
      ReviewStage.username => prediction['label'] is String,
    };
  }

  Future<Decisions> _run(_Job job) async {
    final output = <String, Json>{};
    var pending = job.stages;
    for (var attempt = 0; ; attempt++) {
      if (_closed || (attempt != 0 && job.visible == null)) {
        return {...output, ..._skipped(pending)};
      }
      final operation = pending.length > 1
          ? Operation.commentSender
          : switch (pending.single) {
              ReviewStage.text => Operation.commentText,
              ReviewStage.username => Operation.commentUsername,
              ReviewStage.image => Operation.commentImage,
            };
      try {
        final values = await appPerformance.measure(
          operation,
          () => job.run(pending),
          classify: (results) {
            if (pending.any((s) => !valid(s, results[s.name]))) return .failed;
            return pending.any((s) => results[s.name]?['skipped'] != null)
                ? .cancelled
                : .success;
          },
        );
        for (final stage in pending) {
          final raw = values[stage.name];
          output[stage.name] = valid(stage, raw) || raw?['error'] != null
              ? raw!
              : {'error': '模型未返回有效结果'};
        }
      } catch (error) {
        for (final stage in pending) {
          output[stage.name] = {'error': error.toString()};
        }
      }
      if (attempt == 1) return output;
      final failed = [
        for (final stage in pending)
          if (output[stage.name]!['error'] != null) stage,
      ];
      if (failed.isEmpty) return output;
      pending = failed;
    }
  }
}
