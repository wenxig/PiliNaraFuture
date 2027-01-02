import 'dart:async';
import 'dart:ui' show FramePhase;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';

import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/observability/report_job.dart';
import 'package:pilinarafuture/observability/resources.dart';

export 'package:pilinarafuture/observability/recording.dart' show TraceSpan;
export 'package:pilinarafuture/observability/report.dart';

final appPerformance = PerformanceMonitor();

/// A desktop view can be created before the embedder publishes displays.
/// A zero rate tells Recording to mark the frame's budget as estimated.
double displayRefreshRate(PlatformDispatcher dispatcher) {
  final displays = dispatcher.displays;
  if (displays.isEmpty) return 0;
  if (displays.singleOrNull case final display?) return display.refreshRate;
  // During a desktop monitor change, the view may still point to a display
  // that the embedder has already removed from its map.
  try {
    return dispatcher.implicitView?.display.refreshRate ?? 0;
  } on TypeError {
    return 0;
  } on AssertionError {
    return 0;
  }
}

/// Attaches to the engine only between an explicit start and stop. No widget
/// rebuilds or extra frames are scheduled while the user is recording.
final class PerformanceMonitor extends ChangeNotifier {
  PerformanceMonitor({
    this.limit = const Duration(minutes: 5),
    this.flushTimeout = const Duration(milliseconds: 1250),
    this.prepare = prepareReport,
  });

  final Duration limit;
  final Duration flushTimeout;
  final FutureOr<PerformanceReport> Function(PerformanceReport) prepare;

  Scene scene = Scene.startup;
  Recording? _recording;
  PerformanceReport? _report;
  Timer? _timer;
  Timer? _sampler;
  Completer<void>? _draining;
  int _generation = 0;
  final _pointers = <int, TraceSpan>{};

  PerformanceReport? get report => _report;
  bool get recording => _recording != null && !finishing;
  bool get finishing => _draining != null;

  void recordCache(CacheKind cache, CacheAccess access) {
    if (recording) _recording!.recordCache(cache, access);
  }

  TraceSpan? begin(Operation operation) =>
      recording ? _recording!.begin(operation, scene) : null;

  T measureSync<T>(Operation operation, T Function() task) {
    final span = begin(operation);
    if (span == null) return task();
    try {
      final result = span.run(task);
      span.end();
      return result;
    } catch (_) {
      span.end(Outcome.failed);
      rethrow;
    }
  }

  Future<T> measure<T>(
    Operation operation,
    Future<T> Function() task, {
    Outcome Function(T)? classify,
    bool Function()? cancelled,
  }) => recording
      ? _recording!.measure(
          operation,
          scene,
          task,
          classify: classify,
          cancelled: cancelled,
        )
      : task();

  void start() {
    if (_recording != null || finishing) return;
    _report = null;
    _recording = Recording();
    _timer = Timer(limit, stop);
    _sample();
    _sampler = Timer.periodic(const Duration(seconds: 5), (_) => _sample());
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
    SchedulerBinding.instance.addTimingsCallback(_timings);
    _observeFrame(++_generation);
    notifyListeners();
  }

  void _sample() {
    final active = _recording;
    if (active != null) active.sample(readResources(active.elapsedUs, scene));
  }

  void _pointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      final span = begin(Operation.pointerToFrame);
      if (span != null) _pointers[event.pointer] = span;
    } else if (event is PointerCancelEvent) {
      _pointers.remove(event.pointer)?.end(Outcome.cancelled);
    }
  }

  void _observeFrame(int generation) {
    final binding = SchedulerBinding.instance;
    binding.addPostFrameCallback((_) {
      if (generation != _generation || !recording) return;
      for (final span in _pointers.values) {
        span.end();
      }
      _pointers.clear();
      final dispatcher = binding.platformDispatcher;
      _recording!.submitted(
        dispatcher.frameData.frameNumber,
        scene,
        displayRefreshRate(dispatcher),
      );
      _observeFrame(generation);
    });
  }

  void _timings(List<FrameTiming> batch) {
    final active = _recording;
    if (active == null) return;
    for (final timing in batch) {
      active.rendered(
        timing.frameNumber,
        timing.buildDuration.inMicroseconds,
        timing.rasterDuration.inMicroseconds,
        timing.totalSpan.inMicroseconds,
        vsyncUs: timing.timestampInMicroseconds(FramePhase.vsyncStart),
      );
    }
    if (finishing && !active.awaitingFrames) _finish();
  }

  Future<void> stop() {
    if (_draining case final pending?) return pending.future;
    final active = _recording;
    if (active == null) return Future.value();
    final drained = _draining = Completer<void>();
    _sampler?.cancel();
    _sample();
    active.stop();
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    _pointers.clear();
    _timer?.cancel();
    if (active.awaitingFrames) {
      _timer = Timer(flushTimeout, _finish);
      notifyListeners();
    } else {
      _finish();
    }
    return drained.future;
  }

  void _finish() {
    final report = _recording!.report();
    final pending = _draining!;
    _detach();
    // Stop reading the engine before scheduling work. The snapshot can still
    // be displayed lazily if the platform cannot start a background worker.
    unawaited(_prepare(report, pending));
  }

  Future<void> _prepare(
    PerformanceReport report,
    Completer<void> pending,
  ) async {
    var ready = report;
    try {
      final result = prepare(report);
      if (result is Future<PerformanceReport>) {
        notifyListeners();
        ready = await result;
      } else {
        ready = result;
      }
    } catch (_) {
      // Preserve the original, complete report on an isolate failure.
    }
    if (!identical(_draining, pending)) return;
    _report = ready;
    _complete();
    notifyListeners();
  }

  void _detach() {
    _sampler?.cancel();
    _sampler = null;
    _timer?.cancel();
    _timer = null;
    if (_recording == null) return;
    if (recording) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    }
    _pointers.clear();
    SchedulerBinding.instance.removeTimingsCallback(_timings);
    _generation++;
    _recording = null;
  }

  void _complete() {
    _draining?.complete();
    _draining = null;
  }

  void clear() {
    _detach();
    _complete();
    _report = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _detach();
    _complete();
    super.dispose();
  }
}
