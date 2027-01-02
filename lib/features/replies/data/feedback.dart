import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/replies/data/feedback_marks.dart';
import 'package:pilinarafuture/models_new/reply/sample.dart';

abstract final class ReplyFeedback {
  static const _feedback = 'aiReplyFeedback';
  static const _restored = 'aiReplyAcquittals';

  static Future<FeedbackMarks> get _store async =>
      FeedbackMarks(await Hive.openBox<String>(_feedback));
  static Future<Box<String>> get records async => (await _store).box;
  static bool _exporting = false;

  // Separate from the export queue: exporting must not re-hide a comment.
  static Future<Box<bool>> get _acquittals => Hive.openBox<bool>(_restored);

  static bool validIdentity((String, String) key) =>
      int.tryParse(key.$1) != null &&
      int.tryParse(key.$2) != null &&
      key.$1 != '0' &&
      key.$2 != '0';

  static String _storageKey((String, String) key) =>
      jsonEncode([key.$1, key.$2]);

  static Future<bool> isAcquitted((String, String) key) async {
    if (!validIdentity(key)) return false;
    final box = Hive.isBoxOpen(_restored)
        ? Hive.box<bool>(_restored)
        : await _acquittals;
    return box.get(_storageKey(key)) == true;
  }

  static Future<void> acquit(
    (String, String) key,
    Json comment,
    Json decision,
  ) async {
    final box = await _acquittals;
    final storageKey = _storageKey(key);
    if (box.get(storageKey) == true) return;
    final feedback = await records;
    final id = await feedback.add(
      jsonEncode({
        ...decision,
        'markedAt': DateTime.now().toUtc().toIso8601String(),
        'comment': Map<String, dynamic>.of(comment)..remove('username'),
        'type': '错误屏蔽',
      }),
    );
    try {
      await box.put(storageKey, true);
    } catch (_) {
      await feedback.delete(id);
      rethrow;
    }
  }

  /// Rows built after the first scan can display their final state immediately.
  static bool? cachedMark(ReplySample sample) => Hive.isBoxOpen(_feedback)
      ? FeedbackMarks(Hive.box<String>(_feedback)).lookup(sample.oid, sample.id)
      : null;

  static Future<bool> isMarked(ReplySample sample) {
    Future<bool> lookup(FeedbackMarks marks) =>
        marks.contains(sample.oid, sample.id);
    return Hive.isBoxOpen(_feedback)
        ? lookup(FeedbackMarks(Hive.box<String>(_feedback)))
        : _store.then(lookup);
  }

  static Future<void> mark(ReplySample sample, Future<Json> decision) async {
    final time = DateTime.now().toUtc().toIso8601String();
    final entry = {
      'markedAt': time,
      'comment': sample.toJson(),
      ...await decision,
      'type': '标记为 AI 评论',
    };
    await (await records).add(jsonEncode(entry));
  }

  static Uint8List _encode(List<String> rows) {
    final lines = rows.join('\n');
    return ZipEncoder().encodeBytes(
      Archive()..addFile(ArchiveFile.string('records.jsonl', '$lines\n')),
    );
  }

  static Future<bool> export({
    required Future<bool> Function(Uint8List bytes) save,
    required Future<void> Function() openIssue,
  }) async {
    if (_exporting) return false;
    _exporting = true;
    try {
      final box = await records;
      final snapshot = box.toMap();
      if (snapshot.isEmpty) return false;
      final bytes = await compute(
        _encode,
        snapshot.values.toList(growable: false),
      );
      if (!await save(bytes)) return false;
      await box.deleteAll(snapshot.keys);
      await openIssue();
      return true;
    } finally {
      _exporting = false;
    }
  }
}
