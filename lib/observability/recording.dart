import 'dart:async';

import 'package:pilinarafuture/observability/activity.dart';
import 'package:pilinarafuture/observability/report.dart';

/// Nested work inherits only a recording token and event number. Long lived
/// futures must not retain frame buffers or be able to change a later capture.
final class TraceSpan {
  TraceSpan._(this._now, this._token, this._sample);
  final Object _token;

  /// Carry a parent across awaited work without retaining the recording.
  /// Calling this after completion is safe and does not reopen the span.
  T run<T>(T Function() work) {
    if (_closed) return work();
    return runZoned(work, zoneValues: {_token: _sample.id});
  }

  final int Function() _now;
  SpanSample _sample;
  bool _closed = false;

  void end([Outcome outcome = Outcome.success]) {
    _finish(outcome, _now());
  }

  void _finish(Outcome outcome, int endUs) {
    if (_closed) return;
    _closed = true;
    final s = _sample;
    _sample = (
      id: s.id,
      parent: s.parent,
      operation: s.operation,
      scene: s.scene,
      startUs: s.startUs,
      durationUs: endUs - s.startUs,
      outcome: outcome,
    );
  }
}

typedef _FrameLabel = ({Scene scene, int atUs, double hz});

/// One bounded recording. Stop closes operations immediately, but the engine
/// can still deliver batched timings for frames that were already submitted.
final class Recording {
  Recording({
    int Function()? nowUs,
    this.maxFrames = 36000,
    this.maxSpans = 8192,
  }) : _now = nowUs ?? _clock();

  static int Function() _clock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsedMicroseconds;
  }

  final int Function() _now;
  final int maxFrames;
  final int maxSpans;
  final _token = Object();
  final _resourceWindow = ResourceWindow();
  late final Map<ResourceKind, ResourceActivity> _activity;
  final _spans = <TraceSpan>[];
  final _pending = <int, _FrameLabel>{};
  final _frames = <FrameSample>[];
  final _cadence = FrameCadence();
  final _caches = <CacheKind, Map<CacheAccess, int>>{};
  final _resources = <ResourceSample>[];
  int _omittedSpans = 0, _omittedFrames = 0, _estimatedRates = 0;
  int? _endUs;

  int get elapsedUs => _endUs ?? _now();
  bool get awaitingFrames => _pending.isNotEmpty;

  // Bounded by two small enums; lookups never consume the timeline budget.
  void recordCache(CacheKind cache, CacheAccess access) {
    if (_endUs != null) return;
    final tally = _caches[cache] ??= {};
    tally[access] = (tally[access] ?? 0) + 1;
  }

  TraceSpan? begin(Operation operation, Scene scene) {
    if (_endUs != null) return null;
    if (_spans.length >= maxSpans) {
      _omittedSpans++;
      return null;
    }
    final inherited = Zone.current[_token] as int?;
    // A long-lived timer or stream may still be in the initiating zone.
    // Once that operation ends, its later ticks are independent work.
    final parent = inherited != null && !_spans[inherited]._closed
        ? inherited
        : null;
    final span = TraceSpan._(_now, _token, (
      id: _spans.length,
      parent: parent,
      operation: operation,
      scene: scene,
      startUs: _now(),
      durationUs: 0,
      outcome: Outcome.incomplete,
    ));
    _spans.add(span);
    return span;
  }

  Future<T> measure<T>(
    Operation operation,
    Scene scene,
    Future<T> Function() task, {
    Outcome Function(T)? classify,
    bool Function()? cancelled,
  }) async {
    final span = begin(operation, scene);
    if (span == null) return task();
    var outcome = Outcome.failed;
    try {
      final result = await span.run(task);
      outcome = classify?.call(result) ?? Outcome.success;
      return result;
    } finally {
      // Cancellation may finish a cooperative task normally, or surface as
      // an I/O exception. Keep that distinction out of the failure count.
      span.end(cancelled?.call() == true ? Outcome.cancelled : outcome);
    }
  }

  void sample(ResourceSample resources) {
    if (_endUs == null && _resources.length < 64) _resources.add(resources);
  }

  void submitted(int number, Scene scene, double hz) {
    if (_endUs != null) return;
    if (_pending.length + _frames.length >= maxFrames) {
      _omittedFrames++;
      return;
    }
    if (number < 0 || _pending.containsKey(number)) {
      _omittedFrames++;
      return;
    }
    if (!hz.isFinite || hz <= 0) {
      hz = 60;
      _estimatedRates++;
    }
    _pending[number] = (scene: scene, atUs: _now(), hz: hz);
  }

  void rendered(
    int number,
    int buildUs,
    int rasterUs,
    int totalUs, {
    int? vsyncUs,
  }) {
    final label = _pending.remove(number);
    if (label == null) return;
    _frames.add(
      FrameSample(
        number: number,
        scene: label.scene,
        atUs: label.atUs,
        buildUs: buildUs,
        rasterUs: rasterUs,
        totalUs: totalUs,
        hz: label.hz,
        intervalUs: _cadence.advance(number, label.scene, vsyncUs),
      ),
    );
  }

  void stop() {
    if (_endUs != null) return;
    _endUs = _now();
    _activity = _resourceWindow.delta();
    for (final span in _spans) {
      span._finish(Outcome.incomplete, _endUs!);
    }
  }

  PerformanceReport report() {
    stop();
    return PerformanceReport(
      durationUs: elapsedUs,
      frames: _frames,
      caches: _caches.map((k, v) => MapEntry(k, CacheStats(v))),
      resources: _resources,
      activity: _activity,
      spans: [for (final span in _spans) span._sample],
      omittedFrames: _omittedFrames,
      omittedSpans: _omittedSpans,
      unreportedFrames: _pending.length,
      estimatedRefreshRates: _estimatedRates,
    );
  }
}
