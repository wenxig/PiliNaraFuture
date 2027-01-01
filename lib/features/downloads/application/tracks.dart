import 'package:pilinarafuture/features/downloads/domain/media.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/observability/report.dart';

/// Both streams are started before either is awaited. Only this join can
/// finish the download. An audio failure remains visible if video finishes last.
Future<DownloadStatus> transferTracks({
  required OfflineMedia media,
  required Future<Outcome> Function(OfflineTrack track, {required bool video})
  transfer,
  required void Function() waitingForAudio,
}) async {
  Future<Outcome> run(OfflineTrack track, bool video) async {
    try {
      return await transfer(track, video: video);
    } catch (_) {
      return Outcome.failed;
    }
  }

  final audio = media.audio;
  final video = run(media.video, true);
  var pending = audio != null;
  final sound = audio == null
      ? null
      : run(audio, false).whenComplete(() {
          pending = false;
        });
  final image = await video;
  if (image == Outcome.success && pending) waitingForAudio();
  final result = await sound;
  if (image == Outcome.cancelled || result == Outcome.cancelled) {
    return DownloadStatus.pause;
  }
  if (image != Outcome.success) return DownloadStatus.failDownload;
  if (result != null && result != Outcome.success) {
    return DownloadStatus.failDownloadAudio;
  }
  return DownloadStatus.completed;
}
