import 'dart:async';
import 'dart:collection';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';

typedef ReadOperation<T> = Future<LoadingState<T>> Function(CancelToken token);

/// Explicitly opt in only idempotent lookups. A result is shared while it is
/// being fetched, never cached. Scope identity deliberately ignores equality:
/// logging back into the same user must start a separate read.
final class SharedReads<K, T> {
  SharedReads({required this.parallelism}) {
    if (parallelism < 1) throw ArgumentError.value(parallelism, 'parallelism');
  }

  final int parallelism;
  final _scopes = Map<Object, Map<K, _Read<K, T>>>.identity();
  final _queue = Queue<_Read<K, T>>();
  int _running = 0;

  Future<LoadingState<T>> read(
    Object scope,
    K key,
    ReadOperation<T> load, {
    CancelToken? cancelToken,
  }) {
    if (cancelToken?.isCancelled == true) return Future.value(_cancelled());
    final reads = _scopes[scope] ??= {};
    final pending = reads[key];
    if (pending != null) {
      return observeLoad(
        Operation.sharedRead,
        () => _listen(pending, cancelToken),
      );
    }
    final read = reads[key] = _Read(scope, key, load);
    final result = _listen(read, cancelToken);
    if (_running == parallelism) {
      read.waiting = appPerformance.begin(Operation.requestQueue);
      _queue.addLast(read);
    } else {
      _run(read);
    }
    return result;
  }

  static Failure _cancelled() =>
      Failure(tr('http.response.cancelled'), kind: FailureKind.cancelled);

  Future<LoadingState<T>> _listen(_Read<K, T> read, CancelToken? token) async {
    read.listeners++;
    try {
      final result = read.result.future;
      return token == null
          ? await result
          : await Future.any([
              result,
              token.whenCancel.then((_) => _cancelled()),
            ]);
    } finally {
      if (--read.listeners == 0 && !read.result.isCompleted) {
        _forget(read);
        if (_queue.remove(read)) {
          read.waiting?.end(Outcome.cancelled);
        } else {
          read.token.cancel();
        }
      }
    }
  }

  void _forget(_Read<K, T> read) {
    final reads = _scopes[read.scope];
    if (reads == null || !identical(reads[read.key], read)) return;
    reads.remove(read.key);
    if (reads.isEmpty) _scopes.remove(read.scope);
  }

  Future<void> _run(_Read<K, T> read) async {
    _running++;
    read.waiting?.end();
    try {
      read.result.complete(await read.load(read.token));
    } catch (error, stack) {
      read.result.completeError(error, stack);
    } finally {
      _forget(read);
      _running--;
      if (_queue.isNotEmpty) _run(_queue.removeFirst());
    }
  }
}

final class _Read<K, T> {
  _Read(this.scope, this.key, this.load);
  final Object scope;
  final K key;
  final ReadOperation<T> load;
  final token = CancelToken();
  final result = Completer<LoadingState<T>>();
  TraceSpan? waiting;
  int listeners = 0;
}
