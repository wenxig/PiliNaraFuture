import 'dart:async';

/// Wall clock shown by the player. Resample after each boundary so suspending
/// playback, changing the system time or leaving a page never causes drift.
final class PlayerClock {
  PlayerClock(this.onMinute, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final void Function(DateTime) onMinute;
  final DateTime Function() _now;
  Timer? _timer;

  void start() {
    if (_timer == null) _tick();
  }

  void _tick() {
    final now = _now();
    final delay =
        Duration.microsecondsPerMinute -
        (now.second * Duration.microsecondsPerSecond +
            now.millisecond * Duration.microsecondsPerMillisecond +
            now.microsecond);
    // Timer truncates fractional milliseconds. Round up to avoid a tight
    // loop when starting just before the next minute.
    _timer = Timer(Duration(milliseconds: (delay + 999) ~/ 1000), _tick);
    onMinute(now);
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
