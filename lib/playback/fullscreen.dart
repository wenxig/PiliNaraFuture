import 'dart:async';

import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef _Change = ({Future<void> Function() apply, TraceSpan? span});

/// Publish the requested layout immediately so a tap or Back can reverse it
/// even before the OS acknowledges rotation. Platform effects are serialized
/// and only the most recent unstarted request remains queued.
final class FullscreenSession {
  FullscreenSession({this._observe, required this.onError});

  final TraceSpan? Function(Operation)? _observe;
  final void Function(Type) onError;
  final _fullscreen = signal(false);
  ReadonlySignal<bool> get fullscreen => _fullscreen;
  bool _manual = true;
  bool get manual => _manual;
  bool _closed = false;
  Completer<void>? _settled;
  _Change? _pending;
  TraceSpan? _active;

  Future<void> request(
    bool target, {
    bool manual = true,
    required Future<void> Function() apply,
  }) {
    if (_closed || target == _fullscreen.peek()) {
      return _settled?.future ?? Future.value();
    }
    final running = _settled != null;
    final settled = _settled ??= Completer<void>();
    _active?.end(Outcome.cancelled);
    _pending?.span?.end(Outcome.cancelled);
    _pending = (apply: apply, span: _observe?.call(Operation.fullscreen));
    _manual = manual;
    _fullscreen.value = target;
    if (!running) unawaited(_drain(settled));
    return settled.future;
  }

  Future<void> _drain(Completer<void> settled) async {
    while (_pending != null) {
      final next = _pending!;
      _pending = null;
      _active = next.span;
      try {
        await next.apply();
        next.span?.end();
      } catch (error) {
        next.span?.end(Outcome.failed);
        if (!_closed) onError(error.runtimeType);
      } finally {
        _active = null;
      }
    }
    _settled = null;
    if (!settled.isCompleted) settled.complete();
  }

  void close() {
    _closed = true;
    _active?.end(Outcome.cancelled);
    _pending?.span?.end(Outcome.cancelled);
    _pending = null;
    _settled?.complete();
    _settled = null;
  }
}
