import 'dart:async';

import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/utils/write_buffer.dart';

/// Coalesces replaceable values. Never use for an append log or recovery journal.
final class BufferedBox<E> implements Box<E> {
  BufferedBox(
    this._disk, {
    this.quiet = const Duration(milliseconds: 100),
    this.maxWait = const Duration(milliseconds: 500),
    this.maxKeys = 128,
  });

  final Box<E> _disk;
  final Duration quiet, maxWait;
  final int maxKeys;
  late final _latest = CoalescingWriter<Object, ({E? value, bool remove})>(
    (batch) async {
      final barrier = _barrier;
      if (barrier != null) await barrier.future;
      final values = <Object, E>{};
      final removed = <Object>[];
      for (final entry in batch.entries) {
        if (entry.value.remove) {
          removed.add(entry.key);
        } else {
          values[entry.key] = entry.value.value as E;
        }
      }
      if (values.isNotEmpty) await _disk.putAll(values);
      if (removed.isNotEmpty) await _disk.deleteAll(removed);
      for (final entry in batch.entries) {
        _events.add(BoxEvent(entry.key, entry.value.value, entry.value.remove));
      }
    },
    sync: _disk.flush,
    quiet: quiet,
    maxWait: maxWait,
    maxKeys: maxKeys,
  );
  bool _closing = false;
  Completer<void>? _barrier;
  Map<Object, E?>? _before;
  final _events = StreamController<BoxEvent>.broadcast();

  // Restore writes bypass the queue. Readers keep the old snapshot until all
  // boxes are durable. New user edits stay queued behind the journal commit.
  Box<E> beginRestore(Iterable<String> keys) {
    if (_barrier != null || !_latest.isEmpty) {
      throw StateError('设置正在写入，请重新预览');
    }
    _before = {for (final key in keys) key: _disk.get(key)};
    _barrier = Completer<void>();
    return _disk;
  }

  void endRestore({required bool committed}) {
    final before = _before!;
    _before = null;
    _barrier!.complete();
    _barrier = null;
    if (committed) {
      for (final key in before.keys) {
        final value = _disk.get(key);
        if (value != before[key]) {
          _events.add(BoxEvent(key, value, !_disk.containsKey(key)));
        }
      }
    }
  }

  Future<void> _queue(Map<dynamic, E> values, Iterable<dynamic> removed) {
    if (_closing || !_disk.isOpen) throw StateError('Closed box: $name');
    return _latest.putAll({
      for (final entry in values.entries)
        entry.key as Object: (value: entry.value, remove: false),
      for (final key in removed) key as Object: (value: null, remove: true),
    });
  }

  @override
  E? get(dynamic key, {E? defaultValue}) {
    final item = _latest[key as Object];
    if (item == null) {
      if (_before?.containsKey(key) == true) {
        return _before![key] ?? defaultValue;
      }
      return _disk.get(key, defaultValue: defaultValue);
    }
    return item.remove ? defaultValue : item.value;
  }

  @override
  bool containsKey(dynamic key) {
    final item = _latest[key as Object];
    if (item != null) return !item.remove;
    if (_before?.containsKey(key) == true) return _before![key] != null;
    return _disk.containsKey(key);
  }

  @override
  Future<void> put(dynamic key, E value) => _queue({key: value}, const []);
  @override
  Future<void> putAll(Map<dynamic, E> entries) =>
      entries.isEmpty ? Future.value() : _queue(entries, const []);
  @override
  Future<void> delete(dynamic key) => _queue({}, [key]);
  @override
  Future<void> deleteAll(Iterable<dynamic> keys) => _queue({}, keys.toList());
  @override
  Future<void> flush() async {
    await _barrier?.future;
    await _latest.flush();
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _barrier?.future;
    await _latest.close();
    await _disk.close();
    unawaited(_events.close());
  }

  @override
  Future<void> compact() async {
    await flush();
    await _disk.compact();
  }

  @override
  Future<int> clear() {
    final count = length;
    return deleteAll(keys).then((_) => count);
  }

  @override
  Future<void> deleteFromDisk() async {
    _closing = true;
    await flush();
    await _disk.deleteFromDisk();
    unawaited(_events.close());
  }

  @override
  Stream<BoxEvent> watch({dynamic key}) =>
      key == null ? _events.stream : _events.stream.where((e) => e.key == key);
  @override
  Iterable<dynamic> get keys => _latest.isEmpty && _before == null
      ? _disk.keys
      : ({..._disk.keys, ...?_before?.keys, ..._latest.keys}
          ..removeWhere((k) => !containsKey(k)));
  @override
  Map<dynamic, E> toMap() => {for (final k in keys) k: get(k) as E};
  @override
  Iterable<E> get values => keys.map((k) => get(k) as E);
  @override
  Iterable<E> valuesBetween({dynamic startKey, dynamic endKey}) sync* {
    var started = startKey == null;
    for (final key in keys) {
      if (key == startKey) started = true;
      if (started) yield get(key) as E;
      if (key == endKey) break;
    }
  }

  @override
  int get length => keys.length;
  @override
  bool get isEmpty => keys.isEmpty;
  @override
  bool get isNotEmpty => keys.isNotEmpty;
  @override
  dynamic keyAt(int index) => keys.elementAt(index);
  @override
  E? getAt(int index) => get(keyAt(index));
  @override
  Future<void> putAt(int index, E value) => put(keyAt(index), value);
  @override
  Future<void> deleteAt(int index) => delete(keyAt(index));
  @override
  Future<int> add(E value) async {
    await flush();
    final key = await _disk.add(value);
    await _disk.flush();
    _events.add(BoxEvent(key, value, false));
    return key;
  }

  @override
  Future<Iterable<int>> addAll(Iterable<E> values) async {
    await flush();
    final keys = await _disk.addAll(values);
    await _disk.flush();
    for (final key in keys) {
      _events.add(BoxEvent(key, _disk.get(key), false));
    }
    return keys;
  }

  @override
  bool get isOpen => !_closing && _disk.isOpen;
  @override
  String get name => _disk.name;
  @override
  String? get path => _disk.path;
  @override
  bool get lazy => false;
}
