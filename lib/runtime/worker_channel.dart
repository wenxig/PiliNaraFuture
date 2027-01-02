import 'dart:async';
import 'dart:isolate';

/// A persistent native isolate with exactly one response per request.
/// The client owns ordering and cancellation. The worker sends its input
/// port first, and releases its resources on null. A stopped channel is
/// never reused, so a late startup cannot displace another worker.
final class WorkerChannel<I extends Object, O extends Object> {
  WorkerChannel(this.name, this._serve);
  final String name;
  final FutureOr<void> Function(SendPort) _serve;
  final _port = ReceivePort();
  late final _messages = StreamIterator<Object?>(_port);
  Isolate? _isolate;
  SendPort? _input;
  bool _closed = false;
  bool _busy = false;

  Future<void> start({Duration timeout = const Duration(seconds: 10)}) async {
    if (_closed || _busy || _input != null) {
      throw StateError('Worker unavailable');
    }
    _busy = true;
    try {
      await _start().timeout(timeout);
    } catch (_) {
      abort();
      rethrow;
    } finally {
      _busy = false;
    }
  }

  Future<void> _start() async {
    final isolate = await Isolate.spawn(
      _serve,
      _port.sendPort,
      onExit: _port.sendPort,
      debugName: name,
    );
    if (_closed) {
      isolate.kill(priority: Isolate.immediate);
      throw StateError('Worker stopped during startup');
    }
    _isolate = isolate;
    _input = await _next() as SendPort;
  }

  Future<Object> _next() async {
    if (!await _messages.moveNext() || _messages.current == null || _closed) {
      throw StateError('Worker exited before replying');
    }
    return _messages.current!;
  }

  Future<O> request(I request, {required Duration timeout}) async {
    final input = _input;
    if (_closed || _busy || input == null) {
      throw StateError('Worker unavailable');
    }
    _busy = true;
    try {
      input.send(request);
      return await _next().timeout(timeout) as O;
    } catch (_) {
      // Late responses from a timed-out request must never be reused.
      abort();
      rethrow;
    } finally {
      _busy = false;
    }
  }

  /// Allow a worker with native handles to close them before isolate exit.
  Future<void> close({Duration timeout = const Duration(seconds: 2)}) async {
    if (_closed) return;
    if (_busy || _input == null) {
      abort();
      return;
    }
    _closed = true;
    try {
      _input!.send(null);
      if (await _messages.moveNext().timeout(timeout) &&
          _messages.current != null) {
        _isolate?.kill(priority: Isolate.immediate);
      }
    } on TimeoutException {
      _isolate?.kill(priority: Isolate.immediate);
    } finally {
      _release();
    }
  }

  void abort() {
    if (_closed) return;
    _closed = true;
    _isolate?.kill(priority: Isolate.immediate);
    _release();
  }

  void _release() {
    _input = null;
    _isolate = null;
    unawaited(_messages.cancel());
    _port.close();
  }
}
