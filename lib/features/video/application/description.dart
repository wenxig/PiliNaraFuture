import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/models_new/video/video_detail/desc_v2.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

sealed class DescriptionPart {
  const DescriptionPart(this.text);
  final String text;
}

final class DescriptionText extends DescriptionPart {
  const DescriptionText(super.text);
}

final class Mention extends DescriptionPart {
  const Mention(super.text, this.mid);
  final int mid;
}

final class ChapterTime extends DescriptionPart {
  const ChapterTime(super.text, this.position);
  final Duration position;
}

final class VideoReference extends DescriptionPart {
  const VideoReference.av(super.text, int id) : aid = id, bvid = null;
  const VideoReference.bv(super.text) : aid = null, bvid = text;
  final int? aid;
  final String? bvid;
}

final class DescriptionUrl extends DescriptionPart {
  const DescriptionUrl(super.text);

  static final _id = RegExp(r'^[A-Za-z0-9_-]{11}$');

  /// Only offer a binding for the video addressed by the link itself.
  /// A query parameter on an unrelated site may contain a full YouTube URL.
  String? get youtubeId {
    final uri = Uri.tryParse(text);
    if (uri == null ||
        uri.userInfo.isNotEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    final host = uri.host;
    if (host != 'youtu.be' &&
        host != 'youtube.com' &&
        !host.endsWith('.youtube.com')) {
      return null;
    }
    try {
      final path = uri.pathSegments;
      final candidate = switch (path) {
        [final id, ...] when host == 'youtu.be' => id,
        ['v' || 'e' || 'embed' || 'shorts' || 'live', final id, ...] => id,
        ['u', _, final id, ...] => id,
        _ => uri.queryParameters['v'],
      };
      return candidate != null && _id.hasMatch(candidate) ? candidate : null;
    } on FormatException {
      return null;
    }
  }
}

final _tokens = RegExp(
  // Consume non-time numeric runs once instead of retrying at every digit.
  Constants.urlRegex.pattern +
      r'|av\d+|bv[a-z\d]{10}|(?:\d+[:：])?\d+[:：]\d+|(?<number>\d+)',
  caseSensitive: false,
);

/// Keep server text intact even when a mention or a candidate ID is invalid.
Iterable<DescriptionPart> descriptionParts(Iterable<DescV2> items) sync* {
  for (final item in items) {
    final raw = item.rawText;
    if (raw == null || raw.isEmpty) continue;
    if (item.type == 2) {
      final mid = item.bizId;
      yield mid != null && mid > 0
          ? Mention('@$raw', mid)
          : DescriptionText('@$raw');
      continue;
    }
    if (item.type != 1) {
      yield DescriptionText(raw);
      continue;
    }
    var cursor = 0;
    for (final match in _tokens.allMatches(raw)) {
      if (match.namedGroup('number') != null) continue;
      if (match.start > cursor) {
        yield DescriptionText(raw.substring(cursor, match.start));
      }
      yield _parseToken(match[0]!);
      cursor = match.end;
    }
    if (cursor < raw.length) yield DescriptionText(raw.substring(cursor));
  }
}

DescriptionPart _parseToken(String text) {
  switch (text.substring(0, 2).toLowerCase()) {
    case 'ht':
      return DescriptionUrl(text);
    case 'av':
      final aid = int.tryParse(text.substring(2));
      if (aid != null && aid > 0) return VideoReference.av(text, aid);
    case 'bv':
      if (IdUtils.tryBv2av(text) != null) {
        return VideoReference.bv(text);
      }
    default:
      final position = DurationUtils.tryTimestamp(text);
      if (position != null) return ChapterTime(text, position);
  }
  return DescriptionText(text);
}
