import 'dart:async';

import 'package:pilinarafuture/state/signals.dart';

/// Bounded, paced paging for client-side filters. The delay is incurred only
/// between requests. Reset detaches even an uncancellable, late response.
final class PageFill {
  PageFill({required this.interval});
  final Duration interval;
  final running = signal(false);
  final paused = signal(false);
  Completer<void>? _run;
  Timer? _timer;

  void reset() {
    _timer?.cancel();
    _timer = null;
    final run = _run;
    _run = null;
    running.value = false;
    paused.value = false;
    run?.complete();
  }

  Future<void> start({
    required int limit,
    required bool Function() needsMore,
    required Future<bool> Function() advance,
    Future<void>? pending,
  }) {
    if (_run case final active?) return active.future;
    if (!needsMore()) return Future.value();
    final run = _run = Completer<void>();
    running.value = true;
    paused.value = false;
    var count = 0;

    void finish({bool pause = false, Object? error, StackTrace? stack}) {
      if (_run != run) return;
      _run = null;
      _timer = null;
      paused.value = pause;
      running.value = false;
      if (error == null) {
        run.complete();
      } else {
        run.completeError(error, stack);
      }
    }

    Future<void> step() async {
      try {
        if (pending case final waiting?) {
          pending = null;
          await waiting;
        }
        if (_run != run) return;
        if (!needsMore()) return finish();
        if (count >= limit) return finish(pause: true);
        final advanced = await advance();
        if (_run != run) return;
        ++count;
        if (!needsMore()) return finish();
        if (!advanced || count >= limit) return finish(pause: true);
        _timer = Timer(interval, step);
      } catch (error, stack) {
        finish(error: error, stack: stack);
      }
    }

    unawaited(step());
    return run.future;
  }
}
