import 'dart:async';

/// One pending trailing action per owner. Calls after disposal are ignored,
/// including callbacks scheduled by a descendant that is being removed.
final class Debouncer<T> {
  Debouncer(this._run, {this.delay = const Duration(milliseconds: 200)});
  final void Function(T) _run;
  final Duration delay;
  Timer? _timer;
  bool _disposed = false;

  void schedule(T input) {
    if (_disposed) return;
    cancel();
    _timer = Timer(delay, () {
      _timer = null;
      _run(input);
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _disposed = true;
    cancel();
  }
}
