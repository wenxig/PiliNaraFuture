import 'dart:math' as math;

import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';

final _extension = RegExp(
  r'\.(?:jpe?g|png|webp|gif|avif)$',
  caseSensitive: false,
);
final _transform = RegExp(r'@(?:\d+[a-z]_?)*(\..*)?$', caseSensitive: false);

/// Some callers accept arbitrary resource URLs. Leave those unmodified when
/// the suffix does not identify a supported thumbnail format.
String safeThumbnailUrl(String? source) =>
    source != null && _extension.hasMatch(source)
    ? thumbnailUrl(source)
    : source.http2https;

/// Preserve the CDN's existing transform, including dimensions, codec,
/// unchanged full-quality requests and the configured quality floor.
String thumbnailUrl(String? source, [int minimumQuality = 1]) {
  if (source == null) return '';
  final url = source.startsWith('https://') ? source : source.http2https;
  if (minimumQuality == 100) return url;
  final quality = math.max(minimumQuality, prefs.read(K.defaultPicQa));
  if (url.contains('@')) {
    final match = _transform.firstMatch(url);
    if (match != null) {
      final suffix = match.group(1);
      final prefix = suffix == null
          ? url
          : url.substring(0, url.length - suffix.length);
      return '${prefix}_${quality}q${suffix ?? '.webp'}';
    }
  }
  return '$url@${quality}q.webp';
}
