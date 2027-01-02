import 'dart:async';
import 'dart:convert';

import 'package:hive_ce/hive.dart';

typedef _ReplyId = (String oid, String rpid);

/// A transient index tied to an open feedback box. Only comment IDs and local
/// record keys survive decoding. Closing the box also closes its watch stream.
final class FeedbackMarks {
  FeedbackMarks._(this.box) {
    unawaited(
      box.watch().forEach((event) {
        if (_loading == null && !_loaded) return;
        _replace(
          event.key as Object,
          event.deleted ? null : event.value as String?,
        );
      }),
    );
  }

  static const _batch = 64;
  static final _indexes = Expando<FeedbackMarks>();

  factory FeedbackMarks(Box<String> box) =>
      _indexes[box] ??= FeedbackMarks._(box);

  final Box<String> box;
  bool _loaded = false;
  Future<void>? _loading;
  final _entries = <Object, _ReplyId>{};
  final _keys = <_ReplyId, Set<Object>>{};

  /// A pending index must not be mistaken for an unmarked reply.
  bool? lookup(String oid, String id) {
    if (!_loaded || !box.isOpen) return null;
    // Hive can finish clear() before its broadcast stream drains all deletes.
    return _keys[(oid, id)]?.any(box.containsKey) ?? false;
  }

  Future<bool> contains(String oid, String id) async {
    if (!_loaded) {
      await (_loading ??= _load().whenComplete(() => _loading = null));
    }
    return lookup(oid, id) ?? false;
  }

  Future<void> _load() async {
    // A burst of visible rows should not pay even the first JSON batch inside
    // the same microtask queue as a frame or navigation.
    if (box.length > _batch) {
      await Future<void>.delayed(Duration.zero);
      if (!box.isOpen) return;
    }
    // Snapshot keys, not values. A concurrent export can delete or replace a
    // pending record between batches. Always read its current value.
    final keys = List<Object>.of(box.keys.cast<Object>(), growable: false);
    for (var i = 0; i < keys.length; i++) {
      if (i > 0 && i % _batch == 0) {
        await Future<void>.delayed(Duration.zero);
        if (!box.isOpen) return;
      }
      final key = keys[i];
      _replace(key, box.get(key));
    }
    _loaded = true;
  }

  void _replace(Object key, String? value) {
    final old = _entries.remove(key);
    if (old != null) {
      final keys = _keys[old]!..remove(key);
      if (keys.isEmpty) _keys.remove(old);
    }
    if (value == null) return;
    final id = _decode(value);
    if (id == null) return;
    _entries[key] = id;
    (_keys[id] ??= {}).add(key);
  }

  static _ReplyId? _decode(String line) {
    try {
      final record = jsonDecode(line);
      if (record is! Map || record['type'] == '错误屏蔽') return null;
      final comment = record['comment'];
      if (comment is! Map) return null;
      final oid = comment['oid'];
      final id = comment['rpid'];
      return oid == null || id == null ? null : (oid.toString(), id.toString());
    } on FormatException {
      return null;
    }
  }
}
