import 'dart:async';

import 'package:pilinarafuture/http/transport/request_slot.dart';

enum ThreadStep { more, complete, stopped }

/// Read the remainder of one thread for the tree view. Manual pagination can
/// bring forward a pending timer or join the current page. No retry loop on
/// failures, and no recursion when many filtered pages return immediately.
final class ThreadTraversal {
  ThreadTraversal({
    required this._session,
    required this._next,
    required this._complete,
  });

  final int? Function() _session;
  final Future<ThreadStep> Function() _next;
  final void Function() _complete;
  final _work = RequestSlot();
  Timer? _timer;
  int? _owner;

  bool get running => _owner != null;

  Future<void> start() {
    _owner ??= _session();
    return advance() ?? Future<void>.value();
  }

  /// null indicates that the caller should use ordinary pagination.
  Future<void>? advance() {
    if (!running) return null;
    _timer?.cancel();
    _timer = null;
    if (_owner != _session()) {
      stop();
      return Future<void>.value();
    }
    return _work.run((attempt) async {
      try {
        final step = await _next();
        if (!attempt.current) return;
        if (_owner != _session() || step == ThreadStep.stopped) {
          _owner = null;
        } else if (step == ThreadStep.complete) {
          _owner = null;
          _complete();
        } else {
          _timer = Timer(const Duration(milliseconds: 300), advance);
        }
      } catch (_) {
        if (attempt.current) _owner = null;
        rethrow;
      }
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _owner = null;
    _work.invalidate();
  }
}
