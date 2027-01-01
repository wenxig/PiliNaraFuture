import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/playback/tracks.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show Media;

/// Reusing decoder options on failover must not keep the previous CDN's
/// proxy or a web-only audio address when the new file is already muxed.
Media playbackMedia(
  MediaTracks tracks, {
  bool audioOnly = false,
  Duration? start,
  Map<String, String>? options,
}) {
  final source = tracks.resolve(web: kIsWeb, audioOnly: audioOnly);
  final extras = {
    if (options != null)
      for (final e in options.entries)
        if (e.key != 'http-proxy' && e.key != 'audio') e.key: e.value,
    ...NetworkProxy.mediaOptions(source.transport),
    'audio': ?source.webAudio,
  };
  return Media(
    source.uri,
    start: start,
    extras: extras.isEmpty ? null : extras,
  );
}
