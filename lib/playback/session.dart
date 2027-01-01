import 'dart:async';

import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Does not retain the operation, source, UI, or decoder after loading.
final class SourceLoad {
  SourceLoad._(this._autoplay);
  bool _current = true;
  bool get current => _current;
  bool _autoplay;
  bool get autoplay => _autoplay;
}

typedef _Pending = ({
  SourceLoad load,
  Future<void> Function(SourceLoad) prepare,
  Completer<SourceLoad?> done,
});

/// Serialize decoder initialization and opening. While a native call is in
/// flight, keep only the latest unstarted selection. Superseded completions
/// cannot start playback or change the new selection's loading state.
final class PlaybackSession {
  final status = signal(DataStatus.none);
  bool get processing => status.peek() == DataStatus.loading;
  bool _closed = false;
  bool _running = false;
  SourceLoad? _selected;
  _Pending? _pending;
  final _transport = LatestIntent();
  final rate = LatestIntent();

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
    final done = Completer<SourceLoad?>();
    _pending = (load: selected, prepare: prepare, done: done);
    status.value = DataStatus.loading;
    if (!_running) unawaited(_drain());
    return done.future;
  }

  Future<void> _drain() async {
    _running = true;
    try {
      while (_pending != null) {
        final task = _pending!;
        _pending = null;
        final load = task.load;
        try {
          await task.prepare(load);
          if (load.current) status.value = DataStatus.loaded;
          task.done.complete(load.current ? load : null);
        } catch (error, trace) {
          if (load.current) status.value = DataStatus.error;
          if (load.current) {
            task.done.completeError(error, trace);
          } else {
            task.done.complete(null);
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
    _selected?._current = false;
    _selected = null;
    _pending?.done.complete(null);
    _pending = null;
  }

  /// A new owner can still reuse a fully loaded decoder (e.g. returning
  /// from an overlay). An in-flight selection belongs only to its caller.
  void handoff() {
    _invalidate();
    if (processing) status.value = DataStatus.none;
  }

  void close() {
    _closed = true;
    _invalidate();
    status.value = DataStatus.none;
  }
}
