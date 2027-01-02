import 'dart:async';

/// A cooldown measured from the end of the last accepted request. System
/// clock changes should neither stall a feed nor cause rapid retries.
final class PagePacing {
  PagePacing(this.interval, {Duration Function()? elapsed})
    : _elapsed = elapsed ?? _clock();

  static Duration Function() _clock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  final Duration interval;
  final Duration Function() _elapsed;
  Duration? _finished;
  Timer? _timer;
  Completer<void>? _pending;

  void mark() => _finished = _elapsed();

  Duration get remaining {
    final last = _finished;
    if (last == null) return Duration.zero;
    final since = _elapsed() - last;
    if (since.isNegative || since >= interval) return Duration.zero;
    return interval - since;
  }

  Future<void> wait() {
    if (_pending case final pending?) return pending.future;
    final delay = remaining;
    if (delay == Duration.zero) return Future.value();
    final pending = _pending = Completer<void>();
    _timer = Timer(delay, interrupt);
    return pending.future;
  }

  /// Invalidate the owning request before waking a pending waiter.
  void interrupt() {
    _timer?.cancel();
    _timer = null;
    _pending?.complete();
    _pending = null;
  }

  void reset() {
    _finished = null;
    interrupt();
  }
}
