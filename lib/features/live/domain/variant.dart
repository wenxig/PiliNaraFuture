import 'package:pilinarafuture/models_new/live/live_room_play_info/codec.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/stream.dart';

typedef StreamPath = ({int stream, int format, int codec, int node});

/// All paths point into the very response from which they were chosen.
/// An index from a quality change or a previous room cannot be reused.
final class LiveVariant {
  const LiveVariant._(
    this.streams,
    this.path,
    this.protocol,
    this.format,
    this.track,
  );
  final List<Stream> streams;
  final StreamPath path;
  final String? protocol;
  final String? format;
  final CodecItem track;

  List<String>? get preference {
    if ((protocol, format, track.codecName) case (
      String p,
      String f,
      String c,
    )) {
      return [p, f, c];
    }
    return null;
  }

  String url(String? override) {
    final node = track.urlInfo[path.node];
    return (override ?? node.host) + track.baseUrl + node.extra;
  }

  static Iterable<LiveVariant> _variants(List<Stream> streams) sync* {
    for (final (si, stream) in streams.indexed) {
      for (final (fi, format) in stream.format.indexed) {
        for (final (ci, codec) in format.codec.indexed) {
          for (final (ni, node) in codec.urlInfo.indexed) {
            if (codec.baseUrl.isEmpty) continue;
            if (node.host.isEmpty && !codec.baseUrl.startsWith('http')) {
              continue;
            }
            yield LiveVariant._(
              streams,
              (stream: si, format: fi, codec: ci, node: ni),
              stream.protocolName,
              format.formatName,
              codec,
            );
          }
        }
      }
    }
  }

  static LiveVariant? select(
    List<Stream> streams, {
    List<Object?>? preference,
    int node = 0,
  }) {
    LiveVariant? best;
    var score = -1;
    for (final variant in _variants(streams)) {
      var match = 0;
      if (preference case [String p, String f, String c]
          when variant.protocol == p) {
        match++;
        if (variant.format == f) {
          match++;
          if (variant.track.codecName == c) match++;
        }
      }
      final weight = 2 * match + (variant.path.node == node ? 1 : 0);
      if (weight > score) {
        score = weight;
        best = variant;
        if (weight == 7) break;
      }
    }
    return best;
  }

  LiveVariant? at(StreamPath path) {
    for (final variant in _variants(streams)) {
      if (variant.path == path) return variant;
    }
    return null;
  }

  /// Prefer the current HLS stream when usable, then maximize compatibility
  /// with the receiver. Keep server order for ties, including AV1 fallback.
  String? cast(String? override) {
    String? best;
    int? bestScore;
    for (final variant in _variants(streams)) {
      final address = variant.url(override);
      if (!(variant.protocol?.toLowerCase().contains('hls') ?? false) &&
          !address.toLowerCase().contains('.m3u8')) {
        continue;
      }
      final codec = variant.track.codecName?.toLowerCase() ?? '';
      if (variant.path == path && !codec.contains('av1')) return address;
      final format = variant.format?.toLowerCase() ?? '';
      var score = 0;
      if (format.contains('ts')) score += 40;
      if (format.contains('fmp4')) score += 20;
      if (codec.contains('avc') || codec.contains('h264')) score += 30;
      if (codec.contains('hevc') || codec.contains('h265')) score -= 20;
      if (codec.contains('av1')) score -= 30;
      if (variant.track.currentQn.code == track.currentQn.code) score += 10;
      if (variant.path.node == path.node) score += 5;
      if (bestScore == null || score > bestScore) {
        bestScore = score;
        best = address;
      }
    }
    return best;
  }
}
