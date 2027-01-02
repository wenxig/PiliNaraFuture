import 'dart:async';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/features/downloads/application/backend.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';

final class _Update {
  final token = CancelToken();
  final result = Completer<bool>();
}

/// Refreshing a saved file is independent of the media queue. Deletion or
/// a directory change must still drain writes to the old file before returning.
final class DownloadUpdates {
  DownloadUpdates(this.backend, this.save);
  final DownloadBackend backend;
  final Future<void> Function(BiliDownloadEntryInfo entry) save;
  final _pending =
      Map<BiliDownloadEntryInfo, Map<DownloadPart, _Update>>.identity();

  Future<bool> refresh(BiliDownloadEntryInfo entry, DownloadPart part) {
    final entryJobs = _pending[entry] ??= {};
    final existing = entryJobs[part];
    if (existing != null) return existing.result.future;
    final update = entryJobs[part] = _Update();
    update.result.complete(() async {
      try {
        final ok = await backend.refresh(entry, part, update.token);
        if (update.token.isCancelled) return false;
        // A partial subtitle response may still supply view points and some
        // new tracks. Keep those, without reporting the entire update as OK.
        if (part != DownloadPart.danmaku &&
            (ok || part == DownloadPart.playInfo)) {
          await save(entry);
        }
        return ok && !update.token.isCancelled;
      } catch (_) {
        return false;
      } finally {
        entryJobs.remove(part);
        if (entryJobs.isEmpty) _pending.remove(entry);
      }
    }());
    return update.result.future;
  }

  Future<void> cancel({BiliDownloadEntryInfo? only}) async {
    final jobs = [
      for (final entry in _pending.entries)
        if (only == null || identical(only, entry.key)) ...entry.value.values,
    ];
    for (final job in jobs) {
      job.token.cancel();
    }
    await Future.wait(jobs.map((job) => job.result.future));
  }
}
