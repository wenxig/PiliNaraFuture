import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video.dart';

PlayerConfiguration videoPlayerConfiguration({
  required String videoSync,
  required String autosync,
  String? androidAudioOutput,
}) => PlayerConfiguration(
  logLevel: kDebugMode ? .warn : .error,
  options: {
    'video-sync': videoSync,
    'ao': ?androidAudioOutput,
    if (autosync != '0') 'autosync': autosync,
  },
);

/// mpv needs the surface before the first video parameters arrive. The 1x1
/// idle window between media loads must not size the visible output.
VideoControllerConfiguration videoConfiguration(String? decoder) =>
    VideoControllerConfiguration(
      enableHardwareAcceleration: decoder != null,
      androidAttachSurfaceAfterVideoParameters: false,
      hwdec: decoder ?? 'no',
    );

Future<VideoController> attachVideoOutput(
  Player player, {
  required String? decoder,
}) async {
  final output = await VideoController.create(
    player,
    configuration: videoConfiguration(decoder),
  );
  if (PlatformUtils.isAndroid) player.setProperty('force-window', 'no');
  return output;
}
