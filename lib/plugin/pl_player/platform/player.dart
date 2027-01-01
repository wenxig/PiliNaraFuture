export 'package:media_kit/media_kit.dart'
    if (dart.library.js_interop) 'player_web.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:media_kit/media_kit.dart'
    if (dart.library.js_interop) 'player_web.dart'
    as playback;

import 'package:pilinarafuture/observability/performance.dart';

/// Measures completion of platform commands. Picture readiness is signalled
/// independently, as opening a stream need not render or even play it.
extension PlaybackCommands on playback.Player {
  Future<void> openMedia(playback.Playable source, {bool play = true}) =>
      appPerformance.measure(
        Operation.mediaOpen,
        () => open(source, play: play),
      );

  Future<void> seekMedia(Duration position) =>
      appPerformance.measure(Operation.seek, () => seek(position));
}

/// Position and decoder output are delivered by the player. An open command
/// can complete while the decoder is still initializing. Asking for an mpv
/// string property at that point can block the caller on the platform thread.
extension DecoderDetails on playback.NativePlayer {
  bool get hasOutput {
    final snapshot = state;
    return snapshot.position > Duration.zero ||
        snapshot.width > 0 && snapshot.height > 0 ||
        (snapshot.audioParams.sampleRate ?? 0) > 0 &&
            (snapshot.track.video.id == 'no' ||
                snapshot.tracks.video.every(
                  (track) => track.id == 'auto' || track.id == 'no',
                ));
  }

  String? propertyWhenReady(String name) =>
      !disposed && (kIsWeb || hasOutput) ? getProperty(name) : null;
}

void initializeMediaPlayback() {
  if (!kIsWeb) playback.MediaKit.ensureInitialized();
}
