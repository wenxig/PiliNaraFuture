import 'dart:convert';

typedef MediaTracks = ({String video, String? audio});
typedef MediaPart = ({String url, int? milliseconds});

/// The mpv EDL parameter prefix is the byte count, not the number of Dart
/// UTF-16 code units. This also escapes semicolons, commas and percent signs.
/// https://github.com/mpv-player/mpv/blob/master/DOCS/edl-mpv.rst
String _parameter(String path) => '%${utf8.encode(path).length}%$path';

String concatenateParts(Iterable<MediaPart> parts) {
  final edl = StringBuffer('edl://!no_chapters;');
  for (final part in parts) {
    edl.write(_parameter(part.url));
    if (part.milliseconds case final ms? when ms > 0) {
      edl.write(',length=${ms / 1000}');
    }
    edl.write(';');
  }
  return edl.toString();
}

extension TrackSelection on MediaTracks {
  /// Only the transport address participates in proxy selection. The EDL
  /// is a decoder instruction and never a network destination.
  ({String uri, String transport, String? webAudio}) resolve({
    required bool web,
    bool audioOnly = false,
  }) {
    final separate = audio;
    if (separate == null || separate.isEmpty) {
      return (uri: video, transport: video, webAudio: null);
    }
    if (audioOnly) return (uri: separate, transport: separate, webAudio: null);
    if (web) return (uri: video, transport: video, webAudio: separate);
    final playlist =
        'edl://!no_chapters;${_parameter(video)};!new_stream;!no_chapters;${_parameter(separate)}';
    return (uri: playlist, transport: video, webAudio: null);
  }

  /// Prefer matched video/audio origins. If only audio needs to change,
  /// keep the selected video. Preserve server order and avoid exact repeats.
  List<MediaTracks> backups(Iterable<String> videos, Iterable<String> audios) {
    final alternatives = <MediaTracks>{};
    final candidates = {
      if (audio case final track? when track.isNotEmpty) track,
      ...audios.where((item) => item.isNotEmpty),
    };
    final byHost = <String, String>{};
    for (final item in candidates) {
      final host = Uri.tryParse(item)?.host;
      if (host != null && host.isNotEmpty) byHost.putIfAbsent(host, () => item);
    }
    for (final item in {video, ...videos}) {
      if (item.isEmpty) continue;
      alternatives.add((
        video: item,
        audio: byHost[Uri.tryParse(item)?.host] ?? audio,
      ));
    }
    for (final other in candidates) {
      alternatives.add((video: video, audio: other));
    }
    alternatives.remove(this);
    return alternatives.toList(growable: false);
  }
}
