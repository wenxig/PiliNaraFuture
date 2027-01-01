import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/features/audio/application/source.dart';
import 'package:pilinarafuture/grpc/audio.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/models/video/play/url.dart' show Volume;
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/streams.dart';
import 'package:pilinarafuture/utils/connectivity_utils.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

Future<LoadingState<ListenSource>> resolveAudio(AudioTrack track) =>
    appPerformance.measure(
      Operation.playUrl,
      () async {
        final quality = ConnectivityUtils.isWiFi;
        final result = await AudioGrpc.audioPlayUrl(
          oid: track.oid,
          subId: track.subId,
          itemType: track.itemType,
        );
        if (result case Failure error) return error;
        final preference = await quality
            ? prefs.defaultAudioQa
            : prefs.defaultAudioQaCellular;
        return audioSource(
          result.data,
          track,
          preference,
          choose: VideoUtils.getCdnUrl,
        );
      },
      classify: (result) => result.isSuccess ? Outcome.success : Outcome.failed,
    );

LoadingState<ListenSource> audioSource(
  PlayURLResp response,
  AudioTrack selection,
  int quality, {
  required String Function(Iterable<String>) choose,
}) {
  final streams = response.playerInfo;
  final info =
      streams[selection.part] ??
      streams[selection.oid] ??
      streams.values.singleOrNull;
  if (info != null) {
    final available = info.playDash.audio.where(
      (entry) => entry.baseUrl.isNotEmpty || entry.backupUrl.any(_valid),
    );
    final candidates = <String>[];
    if (available.isNotEmpty) {
      final dash = available.findTargetMedia((e) => e.id, quality);
      candidates
        ..add(dash.baseUrl)
        ..addAll(dash.backupUrl);
    } else if (info.playUrl.durl.firstOrNull case final item?) {
      candidates
        ..add(item.url)
        ..addAll(item.backupUrl);
    }
    final urls = candidates.where(_valid);
    if (urls.isNotEmpty) {
      final path = choose(urls);
      if (path.isNotEmpty) {
        return Success(ListenSource(path, volume: _volume(info)));
      }
    }
  }
  final message = info?.message ?? '';
  return Failure(
    message.isNotEmpty
        ? message
        : response.message.isNotEmpty
        ? response.message
        : null,
    kind: FailureKind.unavailable,
  );
}

bool _valid(String value) => value.isNotEmpty;

Volume? _volume(PlayInfo info) {
  if (!info.hasVolume()) return null;
  final v = info.volume;
  return Volume(
    measuredI: v.measuredI,
    measuredLra: v.measuredLra,
    measuredTp: v.measuredTp,
    measuredThreshold: v.measuredThreshold,
    targetOffset: v.targetOffset,
    targetI: v.targetI,
    targetTp: v.targetTp,
  );
}
