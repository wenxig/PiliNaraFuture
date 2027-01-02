import 'dart:io';

import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'package:pilinarafuture/plugin/pl_player/models/audio_output_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/hwdec_type.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/output.dart';

/// Both the scripted stress run and the interactive track must use the same
/// surface and decoder settings. Leave Android emulation opt-in.
Future<(Player, VideoController)> createBenchmarkOutput({
  required bool software,
}) async {
  final player = Platform.isAndroid
      ? await Player.create(
          configuration: videoPlayerConfiguration(
            videoSync: 'display-resample',
            autosync: '30',
            androidAudioOutput: AudioOutput.defaultValue,
          ),
        )
      : await Player.create();
  try {
    final video = Platform.isAndroid
        ? await attachVideoOutput(
            player,
            decoder: software ? null : HwDecType.kHwdec,
          )
        : await VideoController.create(player);
    return (player, video);
  } catch (_) {
    await player.dispose();
    rethrow;
  }
}
