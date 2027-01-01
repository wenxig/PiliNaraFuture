import 'dart:async';

import 'package:pilinarafuture/models_new/reply/sample.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/services/ai_reply/worker.dart';

typedef AvatarKey = (String oid, String url);

// null means the row has gone away. Check again at dispatch, after scrolling.
typedef Visibility = bool? Function();

class _Job {
  _Job(this.stage, this.run, this.avatar);

  final String stage;
  final Future<Decisions> Function() run;
  final AvatarKey? avatar;
  final owners = <Visibility>[];
  final result = Completer<Json>();

  bool? get visible {
    bool? priority;
    for (final owner in owners) {
      final current = owner();
      if (current == true) return true;
      priority ??= current;
    }
    return priority;
  }
}

/// One serial queue per isolate. Only successful raw avatar predictions can
/// be reused between different comments, never a threshold-dependent verdict.
class PredictionQueue {
  final _pending = <_Job>[];
  final _shared = <AvatarKey, _Job>{};
  final _cache = <AvatarKey, Json>{};
  bool _running = false;

  Future<Json> predict(
    String stage,
    Visibility visible,
    Future<Decisions> Function() run, {
    AvatarKey? avatar,
  }) {
    if (visible() == null) return Future.value({'skipped': '评论已离开'});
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
        return shared.result.future.then(Map<String, dynamic>.of);
      }
      appPerformance.recordCache(.replyAvatar, .miss);
    }
    final job = _Job(stage, run, avatar)..owners.add(visible);
    if (avatar != null) _shared[avatar] = job;
    _pending.add(job);
    if (!_running) unawaited(_drain());
    return job.result.future.then(Map<String, dynamic>.of);
  }

  void clearAvatars() {
    _cache.clear();
    _shared.clear();
  }

  void _forget(_Job job) {
    final key = job.avatar;
    if (key != null && identical(_shared[key], job)) _shared.remove(key);
  }

  void discardUnused() {
    _pending.removeWhere((job) {
      if (job.visible != null) return false;
      _forget(job);
      job.result.complete({'skipped': '评论已离开'});
      return true;
    });
  }

  Future<void> _drain() async {
    _running = true;
    try {
      while (_pending.isNotEmpty) {
        final index = _pending.indexWhere((job) => job.visible == true);
        final job = _pending.removeAt(index < 0 ? 0 : index);
        final value = await _run(job);
        final key = job.avatar;
        if (key != null &&
            identical(_shared[key], job) &&
            value['present'] is num) {
          if (_cache.length >= 256) _cache.remove(_cache.keys.first);
          _cache[key] = value;
        }
        _forget(job);
        job.result.complete(value);
      }
    } finally {
      _running = false;
    }
  }

  Future<Json> _run(_Job job) async {
    // One retry budget for the entire stage, including the avatar download.
    for (var attempt = 0; ; attempt++) {
      if (job.visible == null) return {'skipped': '评论已离开'};
      try {
        final prediction = (await job.run())[job.stage];
        if (prediction == null) throw StateError('模型未返回结果');
        if (prediction['error'] == null || attempt == 1) return prediction;
      } catch (error) {
        if (attempt == 1) return {'error': error.toString()};
      }
    }
  }
}
