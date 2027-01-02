import 'dart:async';

import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/state/signals.dart';

/// The decoder can outlive a page or be shared by two transitioning pages.
/// Keep its user input, hardware feedback and preference writes together.
final class PlaybackVolume {
  PlaybackVolume(double initial) : level = signal(initial);

  final Signal<double> level;
  final visible = signal(false);
  final _mode = LatestIntent();
  Timer? _settle;
  Timer? _hint;
  void Function()? _save;
  double? _beforeDuck;
  bool _closed = false;
  static const _delay = Duration(milliseconds: 200);

  /// Hardware keys can echo each intermediate system change during a drag.
  void hardware(double value, {required bool show}) {
    if (_closed || _settle != null) return;
    level.value = value;
    if (show) _show(const Duration(milliseconds: 800));
  }

  void _show(Duration duration) {
    _hint?.cancel();
    _hint = Timer(duration, () => visible.value = false);
    visible.value = true;
  }

  bool change(double value, {required bool show, void Function()? save}) {
    if (_closed) return false;
    _mode.cancel();
    _settle?.cancel();
    // Temporary gain changes must never replace a user's volume setting.
    if (_beforeDuck == null) _save = save;
    _settle = Timer(_delay, _flush);
    if (show) _show(_delay);
    return _set(value);
  }

  bool _set(double value) {
    if (value == level.peek()) return false;
    level.value = value;
    return true;
  }

  void _flush() {
    _settle?.cancel();
    _settle = null;
    final save = _save;
    _save = null;
    save?.call();
  }

  /// A setting written by another player supersedes our pending gesture.
  bool synchronize(double value) {
    if (_closed) return false;
    _mode.cancel();
    _save = null;
    _flush();
    _beforeDuck = null;
    return _set(value);
  }

  bool duck(bool lower) {
    if (_closed || lower == (_beforeDuck != null)) return false;
    if (lower) {
      final original = _beforeDuck = level.peek();
      return _set(original * .5);
    }
    final original = _beforeDuck!;
    _beforeDuck = null;
    return _set(original);
  }

  /// Do not carry transient gain into a new volume mode. A later gesture,
  /// mode toggle or shutdown revokes the outstanding native request.
  bool Function() switchMode() {
    final active = _mode.begin();
    if (!_closed) {
      _flush();
      duck(false);
    }
    return () => !_closed && active();
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _mode.cancel();
    _hint?.cancel();
    visible.value = false;
    _flush();
  }
}
