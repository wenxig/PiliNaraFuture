import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/services/ai_reply/filter.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/storage_utils.dart';

abstract final class ReplyFeedback {
  static Future<Box<String>> get records =>
      Hive.openBox<String>('aiReplyFeedback');
  static bool _exporting = false;

  static Future<void> mark(ReplySample sample, Future<Json> decision) async {
    final time = DateTime.now().toUtc().toIso8601String();
    final entry = {
      'markedAt': time,
      'comment': sample.toJson(),
      ...await decision,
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
      name: 'ai-reply-${DateTime.now().millisecondsSinceEpoch}.zip',
      bytes: bytes,
    ),
    openIssue: () => LinkOpener.open(
      'https://github.com/wenxig/PiliNaraFuture/issues/new?template=ai-model-feedback.yml',
    ),
  );
}
