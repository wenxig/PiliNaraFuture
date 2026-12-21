export 'package:media_kit/media_kit.dart'
    if (dart.library.js_interop) 'player_web.dart';

import 'package:media_kit/media_kit.dart'
    if (dart.library.js_interop) 'player_web.dart'
    as playback;
import 'package:flutter/foundation.dart' show kIsWeb;

void initializeMediaPlayback() {
  if (!kIsWeb) playback.MediaKit.ensureInitialized();
}
