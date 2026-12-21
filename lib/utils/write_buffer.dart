import 'dart:async';
import 'dart:developer' as developer;

/// Batches replaceable snapshots by identity. Append-only records and commit
/// markers must bypass this queue. Awaiting a write waits for its entire batch.
final class CoalescingWriter<K, V> {
  CoalescingWriter(
    this.persist, {
    this.quiet = const Duration(milliseconds: 100),
    this.maxWait = const Duration(milliseconds: 500),
    this.maxKeys = 128,
    this.sync,
    this.syncQuiet = const Duration(seconds: 5),
    this.syncMaxWait = const Duration(seconds: 10),
  }) : assert(maxKeys > 0);

  static final _drains = <Future<void> Function()>{};
  static Future<void> flushAll() async {
    await Future.wait([for (final drain in _drains.toList()) drain()]);
  }

  final Future<void> Function(Map<K, V>) persist;

  /// Optional durability step for backends that buffer completed writes.
  final Future<void> Function()? sync;
  final Duration quiet, maxWait, syncQuiet, syncMaxWait;
  final int maxKeys;
  final _pending = <K, V>{};
  final _active = <K, V>{};
  Completer<void>? _next;
  Future<void>? _running;
  Timer? _timer, _deadline;
  Timer? _syncTimer, _syncDeadline;
  bool _syncDue = false;
  bool _ready = false;
  bool _closed = false;

  V? operator [](K key) =>
      _pending.containsKey(key) ? _pending[key] : _active[key];
  Iterable<K> get keys => {..._active.keys, ..._pending.keys};
  bool get isEmpty => _running == null && _next == null;

  Future<void> put(K key, V value) => putAll({key: value});
  Future<void> putAll(Map<K, V> values) {
    if (_closed) throw StateError('Write buffer closed');
    if (values.isEmpty) return Future.value();
    _drains.add(flush);
    final batch = _next ??= Completer<void>();
    _pending.addAll(values);
    if (sync != null && !_syncDue) _scheduleSync();
    _timer?.cancel();
    if (_pending.length >= maxKeys) {
      _dispatch();
    } else {
      _timer = Timer(quiet, _dispatch);
      _deadline ??= Timer(maxWait, _dispatch);
    }
    return batch.future;
  }

  void _scheduleSync() {
    _syncTimer?.cancel();
    _syncTimer = Timer(syncQuiet, _autoSync);
    _syncDeadline ??= Timer(syncMaxWait, _autoSync);
  }

  Future<void> _autoSync() async {
    try {
      await flush();
    } catch (error, stack) {
      developer.log(
        'Automatic storage flush failed',
        name: 'storage',
        error: error,
        stackTrace: stack,
      );
    }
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
    final shouldSync = _syncDue;
    _syncDue = false;
    batch.complete(
      Future.sync(() async {
        try {
          if (_active.isNotEmpty) {
            await persist(Map<K, V>.unmodifiable(_active));
          }
          if (shouldSync) await sync!();
        } catch (_) {
          if (shouldSync && !_closed && !_syncDue) _scheduleSync();
          rethrow;
        }
      }).whenComplete(() {
        _active.clear();
        _running = null;
        if (_ready) _dispatch();
        if (isEmpty && _syncTimer == null) {
          _drains.remove(flush);
        }
      }),
    );
  }

  Future<void> flush() async {
    // A sync-only batch shares the same serial path as normal writes.
    if (_syncTimer != null) {
      _syncTimer?.cancel();
      _syncDeadline?.cancel();
      _syncTimer = _syncDeadline = null;
      _syncDue = true;
      _next ??= Completer<void>();
    }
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
