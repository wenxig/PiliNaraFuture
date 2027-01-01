import 'package:pilinarafuture/features/downloads/application/backend.dart';
import 'package:pilinarafuture/features/downloads/application/lane.dart';
import 'package:pilinarafuture/features/downloads/application/tracks.dart';
import 'package:pilinarafuture/features/downloads/domain/media.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/observability/performance.dart';

/// The worker never selects another queue entry. Metadata, media and final
/// persistence have distinct outcomes and share a single cancellation lease.
final class DownloadWorker {
  const DownloadWorker(this.backend);
  final DownloadBackend backend;

  Future<DownloadStatus> run(
    DownloadAttempt job, {
    required bool cachePlayInfo,
    required Future<void> Function() save,
    required void Function(DownloadStatus) status,
    required DownloadProgress progress,
  }) async {
    final entry = job.entry;
    final token = job.token;
    final span = appPerformance.begin(Operation.downloadPrepare);
    late final OfflineMedia media;
    var failure = DownloadStatus.failDanmaku;
    try {
      status(DownloadStatus.getDanmaku);
      job.check();
      if (!await backend.danmaku(entry, token)) {
        span?.end(job.cancelled ? Outcome.cancelled : Outcome.failed);
        return job.cancelled ? DownloadStatus.pause : failure;
      }
      job.check();
      failure = DownloadStatus.failPlayUrl;
      status(DownloadStatus.getPlayUrl);
      job.check();
      media = await backend.resolve(entry, token);
      job.check();
      media.applyTo(entry);
      await backend.prepare(entry, media, token, cachePlayInfo: cachePlayInfo);
      job.check();
      await save();
      job.check();
      span?.end();
    } catch (_) {
      span?.end(job.cancelled ? Outcome.cancelled : Outcome.failed);
      return job.cancelled ? DownloadStatus.pause : failure;
    }

    status(DownloadStatus.downloading);
    return transferTracks(
      media: media,
      waitingForAudio: () {
        if (!job.cancelled) status(DownloadStatus.audioDownloading);
      },
      transfer: (track, {required video}) {
        job.check();
        return backend.transfer(
          entry,
          track,
          token,
          progress: video
              ? (received, total) {
                  if (!job.cancelled) progress(received, total);
                }
              : null,
        );
      },
    );
  }
}
