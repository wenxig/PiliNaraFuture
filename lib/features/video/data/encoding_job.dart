import 'dart:async';

/// The event loop can stop while its native handle is still being acquired.
/// Cancellation and shutdown signal completion. Only the owner releases the
/// handle, after the event callback has returned, including on setup errors.
final class EncodingJob<H extends Object> {
  final _result = Completer<bool>();
  bool _started = false;
  bool get finished => _result.isCompleted;

  void finish(bool success) {
    if (!finished) _result.complete(success);
  }

  Future<bool> run({
    required Future<H> Function() acquire,
    required void Function(H) start,
    required void Function(H) release,
  }) async {
    if (_started) throw StateError('Encoder already started');
    _started = true;
    if (finished) return false;
    H? handle;
    try {
      handle = await acquire();
      if (!finished) start(handle);
      return await _result.future;
    } finally {
      finish(false);
      if (handle != null) release(handle);
    }
  }
}
