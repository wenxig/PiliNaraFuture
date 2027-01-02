import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;

import 'package:pilinarafuture/features/downloads/data/download_directory.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/storage/replace_file.dart';
import 'package:pilinarafuture/utils/write_buffer.dart';

/// Progress may be coalesced. A pause and a completed entry are barriers.
/// Persist the completion marker before making it visible to library readers.
final class DownloadEntryStore {
  final _writes = CoalescingWriter<String, String>((entries) async {
    await Future.wait([
      for (final item in entries.entries)
        replaceText(File(item.key), item.value),
    ]);
  });
  String _file(BiliDownloadEntryInfo entry) =>
      path.join(entry.entryDirPath, DownloadDirectory.metadata);

  void checkpoint(BiliDownloadEntryInfo entry) {
    // Transient checkpoint failures are retried by the next snapshot. The
    // mandatory final barrier still propagates a failure to the queue.
    _writes.put(_file(entry), jsonEncode(entry.toJson())).ignore();
  }

  Future<void> save(
    BiliDownloadEntryInfo entry, {
    bool complete = false,
  }) async {
    final data = entry.toJson();
    if (complete) data['is_completed'] = true;
    final pending = _writes.put(_file(entry), jsonEncode(data));
    await Future.wait([pending, _writes.flush()]);
  }

  Future<void> flush() => _writes.flush();
  Future<void> close() => _writes.close();
}
