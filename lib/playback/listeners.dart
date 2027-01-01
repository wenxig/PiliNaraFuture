import 'package:flutter/foundation.dart';

/// Dispatches a high-rate stream without cloning the subscriptions per tick.
/// New listeners join the next dispatch. Removed listeners, including those
/// detached inside a nested dispatch, are skipped immediately.
final class ValueListeners<T> {
  final List<ValueChanged<T>?> _listeners = [];
  int get length => _listeners.length;
  int _depth = 0;
  bool _compact = false;

  void add(ValueChanged<T> listener) {
    if (!_listeners.contains(listener)) _listeners.add(listener);
  }

  void remove(ValueChanged<T> listener) {
    final at = _listeners.indexOf(listener);
    if (at == -1) return;
    if (_depth == 0) {
      _listeners.removeAt(at);
    } else {
      _listeners[at] = null;
      _compact = true;
    }
  }

  void clear() {
    if (_depth == 0) {
      _listeners.clear();
    } else {
      _listeners.fillRange(0, _listeners.length, null);
      _compact = true;
    }
  }

  void emit(T value) {
    final count = _listeners.length;
    if (count == 0) return;
    _depth++;
    try {
      for (var i = 0; i < count; i++) {
        try {
          _listeners[i]?.call(value);
        } catch (error, trace) {
          FlutterError.reportError(
            FlutterErrorDetails(
              exception: error,
              stack: trace,
              library: 'playback',
              context: ErrorDescription('while notifying a listener of $T'),
            ),
          );
        }
      }
    } finally {
      if (--_depth == 0 && _compact) {
        _listeners.removeWhere((listener) => listener == null);
        _compact = false;
      }
    }
  }
}
