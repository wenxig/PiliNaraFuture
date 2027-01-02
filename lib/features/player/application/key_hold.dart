import 'dart:async';

import 'package:flutter/services.dart' show LogicalKeyboardKey;

enum KeyEnd { released, interrupted, sourceChanged }

/// One action per playback session. A hidden view or an older key-up must
/// never release a successor's key, including after a PiP handoff.
final class PlayerKeyHold {
  ({
    Object owner,
    LogicalKeyboardKey key,
    Timer? timer,
    void Function(KeyEnd)? end,
  })?
  _active;

  void begin(
    Object owner,
    LogicalKeyboardKey key, {
    Timer? timer,
    void Function(KeyEnd)? end,
  }) {
    cancel();
    _active = (owner: owner, key: key, timer: timer, end: end);
  }

  void release(Object owner, LogicalKeyboardKey key) {
    final active = _active;
    if (active != null && identical(owner, active.owner) && key == active.key) {
      _finish(.released);
    }
  }

  void cancel([Object? owner]) {
    if (owner == null || identical(owner, _active?.owner)) {
      _finish(.interrupted);
    }
  }

  /// The session manages its own speed reset when changing source or closing.
  void reset() => _finish(.sourceChanged);

  void _finish(KeyEnd reason) {
    final active = _active;
    if (active == null) return;
    _active = null;
    active.timer?.cancel();
    active.end?.call(reason);
  }
}
