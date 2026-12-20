import 'dart:async';

/// Batches replaceable snapshots by identity. Append-only records and commit
/// markers must bypass this queue. Awaiting a write waits for its entire batch.
final class CoalescingWriter<K, V> {
  CoalescingWriter(
    this.persist, {
    this.quiet = const Duration(milliseconds: 100),
    this.maxWait = const Duration(milliseconds: 500),
    this.maxKeys = 128,
  }) : assert(maxKeys > 0);

  static final _drains = <Future<void> Function()>{};
  static Future<void> flushAll() async {
    await Future.wait([for (final drain in _drains.toList()) drain()]);
  }

  final Future<void> Function(Map<K, V>) persist;
  final Duration quiet, maxWait;
  final int maxKeys;
  final _pending = <K, V>{};
  final _active = <K, V>{};
  Completer<void>? _next;
  Future<void>? _running;
  Timer? _timer, _deadline;
  bool _ready = false;
  bool _closed = false;

  V? operator [](K key) =>
      _pending.containsKey(key) ? _pending[key] : _active[key];
  Iterable<K> get keys => {..._active.keys, ..._pending.keys};
  bool get isEmpty => _active.isEmpty && _pending.isEmpty;

  Future<void> put(K key, V value) => putAll({key: value});
  Future<void> putAll(Map<K, V> values) {
    if (_closed) throw StateError('Write buffer closed');
    if (values.isEmpty) return Future.value();
    _drains.add(flush);
    final batch = _next ??= Completer<void>();
    _pending.addAll(values);
    _timer?.cancel();
    if (_pending.length >= maxKeys) {
      _dispatch();
    } else {
      _timer = Timer(quiet, _dispatch);
      _deadline ??= Timer(maxWait, _dispatch);
    }
    return batch.future;
  }

  void _dispatch() {
    final batch = _next;
    if (batch == null) return;
    _timer?.cancel();
    _deadline?.cancel();
    _deadline = null;
    if (_running != null) {
      _ready = true;
      return;
    }
    _ready = false;
    _next = null;
    _active.addAll(_pending);
    _pending.clear();
    _running = batch.future;
    batch.complete(
      Future.sync(() => persist(Map<K, V>.unmodifiable(_active)))
          .whenComplete(() {
            _active.clear();
            _running = null;
            if (_ready) _dispatch();
            if (isEmpty) _drains.remove(flush);
          }),
    );
  }

  Future<void> flush() async {
    final active = _running;
    final queued = _next?.future;
    _dispatch();
    await Future.wait([?active, ?queued]);
  }

  Future<void> close() {
    _closed = true;
    return flush();
  }
}
