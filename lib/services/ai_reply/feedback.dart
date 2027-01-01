import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/services/ai_reply/rules.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/storage_utils.dart';

abstract final class ReplyFeedback {
  static Future<Box<String>> get records =>
      Hive.openBox<String>('aiReplyFeedback');
  static bool _exporting = false;

  // Separate from the export queue: exporting must not re-hide a comment.
  static Future<Box<bool>> get _acquittals =>
      Hive.openBox<bool>('aiReplyAcquittals');

  static bool validIdentity((String, String) key) =>
      int.tryParse(key.$1) != null &&
      int.tryParse(key.$2) != null &&
      key.$1 != '0' &&
      key.$2 != '0';

  static Future<bool> isAcquitted((String, String) key) async =>
      validIdentity(key) &&
      (await _acquittals).get(jsonEncode([key.$1, key.$2])) == true;

  static Future<void> acquit(
    (String, String) key,
    Json comment,
    Json decision,
  ) async {
    final box = await _acquittals;
    final storageKey = jsonEncode([key.$1, key.$2]);
    if (box.get(storageKey) == true) return;
    final feedback = await records;
    final id = await feedback.add(
      jsonEncode({
        ...decision,
        'markedAt': DateTime.now().toUtc().toIso8601String(),
        'comment': comment,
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

  static Future<bool> isMarked(ReplySample sample) async {
    for (final value in (await records).values) {
      try {
        final record = jsonDecode(value);
        final comment = record is Map ? record['comment'] : null;
        if (comment is Map &&
            record['type'] != '错误屏蔽' &&
            comment['oid']?.toString() == sample.oid &&
            comment['rpid']?.toString() == sample.id) {
          return true;
        }
      } catch (_) {
        continue;
      }
    }
    return false;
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
      final lines = snapshot.values.join('\n');
      final bytes = await Isolate.run(
        () => ZipEncoder().encodeBytes(
          Archive()..addFile(ArchiveFile.string('records.jsonl', '$lines\n')),
        ),
      );
      if (!await save(bytes)) return false;
      await box.deleteAll(snapshot.keys);
      await openIssue();
      return true;
    } finally {
      _exporting = false;
    }
  }

  static Future<bool> exportToFile() => export(
    save: (bytes) => StorageUtils.saveBytes2File(
      mimeType: 'application/zip',
      name: 'ai-reply-${DateTime.now().millisecondsSinceEpoch}.zip',
      bytes: bytes,
    ),
    openIssue: () => LinkOpener.open(
      'https://github.com/wenxig/PiliNaraFuture/issues/new?template=ai-model-feedback.yml',
    ),
  );
}
