/// Admit the first action in each interval. No callbacks are retained
/// and a new view never inherits a previous view's cooldown.
final class Throttle {
  Throttle([this.interval = const Duration(milliseconds: 500)]);
  final Duration interval;
  final _elapsed = Stopwatch();

  bool tryAcquire() {
    if (_elapsed.isRunning && _elapsed.elapsed < interval) return false;
    _elapsed
      ..reset()
      ..start();
    return true;
  }

  void reset() => _elapsed.stop();
}
