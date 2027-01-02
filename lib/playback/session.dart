import 'dart:async';

import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/observability/activity.dart';
import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Does not retain the operation, source, UI, or decoder after loading.
final class SourceLoad {
  SourceLoad._(this._autoplay);
  bool _current = true;
  bool get current => _current;
  bool _autoplay;
  bool get autoplay => _autoplay;
  bool _reopening = false;
}

final class _Pending {
  _Pending(this.load, this.prepare, this.span, this.wait);
  final SourceLoad load;
  final Future<bool> Function(SourceLoad) prepare;
  final TraceSpan? span;
  final TraceSpan? wait;
  final done = Completer<SourceLoad?>();

  void finish(bool applied) {
    wait?.end(Outcome.cancelled);
    span?.end(applied ? Outcome.success : Outcome.cancelled);
    done.complete(applied ? load : null);
  }
}

/// Serialize decoder initialization, source selection and recovery. While a
/// native call is in flight, keep only the latest unstarted selection.
final class PlaybackSession {
  PlaybackSession({this._observe}) {
    ResourceWindow.opened(ResourceKind.playback);
  }

  final TraceSpan? Function(Operation)? _observe;
  final status = signal(DataStatus.none);
  bool get processing => status.peek() == DataStatus.loading;
  bool get reopening => _selected?._reopening ?? false;
  bool _closed = false;
  bool _running = false;
  SourceLoad? _selected;
  _Pending? _pending;
  final _transport = LatestIntent();
  final rate = LatestIntent();
  final seek = LatestIntent();

  bool Function() command({required bool playing}) {
    _selected?._autoplay = playing;
    return _transport.begin();
  }

  Future<SourceLoad?> open({
    required bool autoplay,
    required Future<void> Function(SourceLoad) prepare,
  }) {
    if (_closed) return Future.value();
    _invalidate();
    final selected = _selected = SourceLoad._(autoplay);
    final span = _observe?.call(Operation.mediaSource);
    final task = _pending = _Pending(
      selected,
      (load) async {
        await prepare(load);
        return load.current;
      },
      span,
      _wait(span),
    );
    status.value = DataStatus.loading;
    if (!_running) unawaited(_drain());
    return task.done.future;
  }

  /// A retry must not preempt a primary open or revive a manually paused
  /// stream. Recheck after waiting for native I/O, including the first open.
  Future<bool> reopen(
    Future<bool> Function(SourceLoad) run, {
    bool manual = false,
    bool allowPaused = false,
  }) async {
    final selected = _selected;
    if (selected == null || selected._reopening || _pending != null) {
      return false;
    }
    if (manual) command(playing: true);
    if (!selected.autoplay && !allowPaused) return false;
    selected._reopening = true;
    try {
      final span = _observe?.call(Operation.mediaReopen);
      final task = _pending = _Pending(
        selected,
        (load) async {
          if (!load.autoplay && !allowPaused) return false;
          seek.cancel();
          return run(load);
        },
        span,
        _wait(span),
      );
      if (!_running) unawaited(_drain());
      final result = await task.done.future;
      return result?.current ?? false;
    } finally {
      selected._reopening = false;
    }
  }

  TraceSpan? _wait(TraceSpan? parent) {
    if (!_running || parent == null) return null;
    return parent.run(() => _observe?.call(Operation.mediaWait));
  }

  Future<void> _drain() async {
    _running = true;
    try {
      while (_pending != null) {
        final task = _pending!;
        _pending = null;
        final load = task.load;
        try {
          task.wait?.end();
          // The loop can still be in a previous source's zone when a queued
          // selection starts. Use this task's own parent, including on retry.
          final applied =
              await (task.span?.run(() => task.prepare(load)) ??
                  task.prepare(load));
          if (applied && load.current) status.value = DataStatus.loaded;
          task.finish(applied && load.current);
        } catch (error, trace) {
          if (load.current) status.value = DataStatus.error;
          if (load.current) {
            task.span?.end(Outcome.failed);
            task.done.completeError(error, trace);
          } else {
            task.finish(false);
          }
        }
      }
    } finally {
      _running = false;
    }
  }

  void _invalidate() {
    _transport.cancel();
    rate.cancel();
    seek.cancel();
    _selected?._current = false;
    _selected = null;
    _pending?.finish(false);
    _pending = null;
  }

  /// A new owner can still reuse a fully loaded decoder (e.g. returning
  /// from an overlay). An in-flight selection belongs only to its caller.
  void handoff() {
    final previous = _selected;
    _invalidate();
    if (processing) {
      status.value = DataStatus.none;
    } else if (previous != null && status.peek() == DataStatus.loaded) {
      _selected = SourceLoad._(previous.autoplay);
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    ResourceWindow.released(ResourceKind.playback);
    _invalidate();
    status.value = DataStatus.none;
  }
}
