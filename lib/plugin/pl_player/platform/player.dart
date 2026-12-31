export 'package:media_kit/media_kit.dart'
    if (dart.library.js_interop) 'player_web.dart';

import 'package:media_kit/media_kit.dart'
    if (dart.library.js_interop) 'player_web.dart'
    as playback;
import 'package:flutter/foundation.dart' show kIsWeb;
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

void initializeMediaPlayback() {
  if (!kIsWeb) playback.MediaKit.ensureInitialized();
}
