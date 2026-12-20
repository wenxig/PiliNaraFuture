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
    },
    quiet: quiet,
    maxWait: maxWait,
    maxKeys: maxKeys,
  );
  bool _closing = false;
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
    final item = _latest[key];
    if (item == null) return _disk.get(key, defaultValue: defaultValue);
    return item.remove ? defaultValue : item.value;
  }

  @override
  bool containsKey(dynamic key) {
    final item = _latest[key];
    return item == null ? _disk.containsKey(key) : !item.remove;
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
    await _latest.flush();
    await _disk.flush();
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _latest.close();
    await _disk.close();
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
  }

  @override
  Stream<BoxEvent> watch({dynamic key}) => _disk.watch(key: key);
  @override
  Iterable<dynamic> get keys => _latest.isEmpty
      ? _disk.keys
      : ({..._disk.keys, ..._latest.keys}..removeWhere((k) => !containsKey(k)));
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
    return _disk.add(value);
  }

  @override
  Future<Iterable<int>> addAll(Iterable<E> values) async {
    await flush();
    return _disk.addAll(values);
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
