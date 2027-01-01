import 'dart:async';

/// Share only pending work. Forgetting a key permits a new run without
/// redirecting existing waiters or letting an old completion erase its successor.
final class InFlight<K, V> {
  InFlight() : _pending = {};
  InFlight.identity() : _pending = Map.identity();

  final Map<K, Future<V>> _pending;

  Future<V> run(K key, Future<V> Function() task) {
    final active = _pending[key];
    if (active != null) return active;
    final result = Completer<V>();
    _pending[key] = result.future;

    Future<void> start() async {
      try {
        result.complete(await task());
      } catch (error, trace) {
        result.completeError(error, trace);
      } finally {
        if (identical(_pending[key], result.future)) _pending.remove(key);
      }
    }

    unawaited(start());
    return result.future;
  }

  bool contains(K key) => _pending.containsKey(key);

  void forget(K key) {
    _pending.remove(key);
  }

  void clear() => _pending.clear();
}
