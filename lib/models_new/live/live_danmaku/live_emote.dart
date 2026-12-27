class BaseEmote {
  final String url;
  final String emoticonUnique;
  final double width;
  final double height;

  BaseEmote.fromJson(Map<String, dynamic> json)
    : url = _url(json['url']),
      emoticonUnique = json['emoticon_unique'] as String? ?? '',
      width = _dimension(json['width']),
      height = _dimension(json['height'] ?? json['width']);

  static double _dimension(dynamic value) =>
      value is num && value.isFinite && value > 0 ? value.toDouble() : 1;

  static String _url(dynamic raw) {
    if (raw is! String) return '';
    final uri = Uri.tryParse(raw);
    if (uri == null ||
        uri.host.isEmpty ||
        !const ['', 'http', 'https'].contains(uri.scheme)) {
      return '';
    }
    return uri.replace(scheme: 'https').toString();
  }

  double get aspectRatio => (width / height).clamp(.25, 4.0);

  static Map<String, BaseEmote>? parseMap(dynamic raw) {
    if (raw is! Map || raw.isEmpty) return null;
    final result = <String, BaseEmote>{};
    for (final entry in raw.entries) {
      if (entry.key is String &&
          entry.key.isNotEmpty == true &&
          entry.value is Map<String, dynamic>) {
        final image = BaseEmote.fromJson(entry.value);
        if (image.url.isNotEmpty) result[entry.key] = image;
      }
    }
    return result.isEmpty ? null : result;
  }

  Map<String, dynamic> toJson() => {
    'url': url,
    'emoticon_unique': emoticonUnique,
    'width': width,
    'height': height,
  };
}
