import 'package:pilinarafuture/settings/buffered_box.dart';
import 'package:hive_ce/hive.dart';
import 'package:synchronized/synchronized.dart';

/// Only records changed configuration addresses. Credentials are excluded by
/// the caller before building the patch. A missing entry means delete.
final class RestoreBatch {
  RestoreBatch(this.boxes, this.journal);
  final Map<String, Box<dynamic>> boxes;
  final Box<dynamic> journal;
  static const _pending = 'pending';
  static final _lock = Lock();

  Future<void> recover() async {
    final raw = journal.get(_pending);
    if (raw == null) return;
    final patch = <String, Map<String, Object?>>{};
    for (final entry in (raw as Map).entries) {
      patch[entry.key as String] = Map<String, Object?>.from(
        entry.value as Map,
      );
    }
    await _apply(patch, boxes);
    await _finish();
  }

  Future<void> commit(Map<String, Map<String, Object?>> Function() prepare) =>
      _lock.synchronized(() async {
        await recover();
        final patch = prepare();
        final before = <String, Map<String, Object?>>{
          for (final entry in patch.entries)
            entry.key: {
              for (final key in entry.value.keys)
                key: boxes[entry.key]!.get(key),
            },
        };
        final targets = Map.of(boxes);
        final held = <BufferedBox<dynamic>>[];
        var committed = false;
        try {
          for (final entry in patch.entries) {
            final box = boxes[entry.key]!;
            if (box is BufferedBox<dynamic>) {
              targets[entry.key] = box.beginRestore(entry.value.keys);
              held.add(box);
            }
          }
          await journal.put(_pending, before);
          await journal.flush();
          try {
            await _apply(patch, targets);
          } catch (_) {
            await _apply(before, targets);
            await _finish();
            rethrow;
          }
          await _finish();
          committed = true;
        } finally {
          for (final box in held) {
            box.endRestore(committed: committed);
          }
        }
      });

  Future<void> _apply(
    Map<String, Map<String, Object?>> patch,
    Map<String, Box<dynamic>> targets,
  ) async {
    for (final entry in patch.entries) {
      final box = targets[entry.key]!;
      final writes = box.putAll({
        for (final e in entry.value.entries)
          if (e.value != null) e.key: e.value,
      });
      final deletes = box.deleteAll(
        entry.value.keys.where((k) => entry.value[k] == null).toList(),
      );
      await Future.wait([writes, deletes]);
      await box.flush();
    }
  }

  Future<void> _finish() async {
    await journal.delete(_pending);
    await journal.flush();
  }
}
