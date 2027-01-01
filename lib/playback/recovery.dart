import 'dart:async';

import 'package:pilinarafuture/runtime/throttle.dart';

enum RecoveryAction {
  backup(Duration(seconds: 1)),
  retry(Duration(seconds: 3)),
  live(Duration(seconds: 3));

  const RecoveryAction(this.delay);
  final Duration delay;
}

/// One recovery attempt per failed stream. Repeated decoder errors must not
/// postpone the first attempt, or cause a burst of live-room requests.
final class PlaybackRecovery {
  final _retry = Throttle(const Duration(seconds: 10));
  Timer? _timer;
  RecoveryAction? _action;

  void schedule(RecoveryAction action, void Function() run) {
    if (_action case final pending?) {
      if (pending.delay <= action.delay) return;
    }
    if (action == .retry && !_retry.tryAcquire()) return;
    _timer?.cancel();
    _action = action;
    _timer = Timer(action.delay, () {
      _action = null;
      _timer = null;
      run();
    });
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    _action = null;
    _retry.reset();
  }
}
