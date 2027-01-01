import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'package:pilinarafuture/domain/elapsed.dart';
import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/playback/listeners.dart';

typedef DanmakuTime = ({int ms, bool preview, bool replace});

/// Scrubbing belongs to the canvas. It never writes the media position,
/// history, resume target, or statistics. A pointer can outpace the display,
/// so listeners see only the latest target at the start of each frame.
final class DanmakuClock {
  DanmakuClock({this.now = elapsedTime});
  final Duration Function() now;
  final _listeners = ValueListeners<DanmakuTime>();
  final _seek = LatestIntent();
  int? _actual;
  int? _queued, _preview, _frame;
  Duration? _jumpedAt;
  @visibleForTesting
  int get listenerCount => _listeners.length;
  bool get previewing => _frame != null || _preview != null;

  void addListener(ValueChanged<DanmakuTime> callback) =>
      _listeners.add(callback);
  void removeListener(ValueChanged<DanmakuTime> callback) =>
      _listeners.remove(callback);
  DanmakuTime current(int fallback) => (
    ms: _preview ?? _actual ?? max(0, fallback),
    preview: _preview != null,
    replace: true,
  );

  void sample(Duration position) {
    final ms = max(0, position.inMilliseconds);
    if (_jumpedAt case final start?) {
      // The decoder may deliver the end of the old stream after seekMedia
      // has completed. Release the guard on acknowledgement or bounded timeout.
      final elapsed = (now() - start).inMilliseconds;
      final delta = ms - _actual!;
      if (elapsed < 1500 && (delta < -250 || delta > 350 + elapsed * 4)) return;
      _jumpedAt = null;
    }
    if (_actual == ms) return;
    _actual = ms;
    if (!previewing) _listeners.emit((ms: ms, preview: false, replace: false));
  }

  void preview(Duration target) {
    _queued = max(0, target.inMilliseconds);
    _frame ??= SchedulerBinding.instance.scheduleFrameCallback((_) {
      _frame = null;
      final ms = _queued!;
      _queued = null;
      if (_preview == ms) return;
      _preview = ms;
      _listeners.emit((ms: ms, preview: true, replace: true));
    });
  }

  void _stopPreview() {
    if (_frame case final id?) {
      SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    }
    _frame = _preview = _queued = null;
  }

  void cancelPreview(int fallback) {
    if (!previewing) return;
    _stopPreview();
    refresh(fallback);
  }

  void refresh(int fallback) => _listeners.emit(current(fallback));

  Future<void> seek(
    Duration target,
    Future<void> Function(Duration) move,
    int Function() position,
  ) async {
    final currentSeek = _seek.begin();
    _stopPreview();
    _jumpedAt = now();
    _actual = max(0, target.inMilliseconds);
    refresh(0);
    try {
      await move(target);
    } catch (_) {
      if (currentSeek()) {
        _jumpedAt = null;
        _actual = max(0, position());
        if (!previewing) refresh(0);
      }
      rethrow;
    }
  }

  void reset(Duration? initial) {
    _seek.cancel();
    _stopPreview();
    _jumpedAt = null;
    _actual = initial?.inMilliseconds;
  }

  void close() {
    reset(null);
    _listeners.clear();
  }
}
