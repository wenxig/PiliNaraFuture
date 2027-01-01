/// Untrusted URLs can contain escaped path separators or device names.
/// Preserve the original extension, reserving room for collision suffixes.
final class ExportNames {
  static final _unsafe = RegExp(
    r'[\\/:*?"<>|\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]',
  );
  static final _edges = RegExp(r'^[.\s]+|[.\s]+$');
  static final _reserved = RegExp(
    r'^(con|prn|aux|nul|com[1-9]|lpt[1-9])(\.|$)',
    caseSensitive: false,
  );
  static const _media = {
    'avif',
    'bmp',
    'gif',
    'heic',
    'heif',
    'jpeg',
    'jpg',
    'jxl',
    'png',
    'tif',
    'tiff',
    'webp',
    'apng',
    'mp4',
    'mov',
    'm4v',
    'webm',
  };
  static final _extension = RegExp(r'\.[a-zA-Z0-9]{1,10}$');

  final _used = <String>{};
  final _next = <String, int>{};

  static String fromUrl(String url, {String fallback = 'image'}) {
    final String raw;
    try {
      raw = Uri.tryParse(url)?.pathSegments.lastOrNull ?? '';
    } on FormatException {
      return fallback;
    }
    var clean = raw.replaceAll(_unsafe, '_').replaceAll(_edges, '');
    if (clean.isEmpty) return fallback;
    if (_reserved.hasMatch(clean)) clean = '_$clean';
    // A CDN resize directive can follow the source extension, and
    // sometimes ends with a different output format (e.g. a.jpg@456w.webp).
    if (!_extension.hasMatch(clean)) {
      final transform = clean.lastIndexOf('@');
      if (transform > 0) {
        final source = clean.substring(0, transform);
        final format = _extension.firstMatch(source)?.group(0);
        if (format != null &&
            _media.contains(format.substring(1).toLowerCase())) {
          clean = source;
        }
      }
    }
    final ext = _extension.firstMatch(clean)?.group(0) ?? '';
    final stem = clean.substring(0, clean.length - ext.length);
    // 48 Unicode scalars take at most 192 UTF-8 bytes.
    final suffix =
        !clean.contains('.') ||
            (ext.isNotEmpty && _media.contains(ext.substring(1).toLowerCase()))
        ? ext
        : '.bin';
    return String.fromCharCodes(stem.runes.take(48)) + suffix;
  }

  /// Names are allocated in source order, even when downloads finish out of
  /// order. Use the same collision rule for folders, albums and ZIP entries.
  String next(String name) {
    final key = name.toLowerCase();
    final ext = _extension.firstMatch(name)?.group(0) ?? '';
    final stem = name.substring(0, name.length - ext.length);
    var n = _next[key] ?? 1;
    while (true) {
      final candidate = n == 1 ? name : '$stem ($n)$ext';
      n++;
      if (_used.add(candidate.toLowerCase())) {
        _next[key] = n;
        return candidate;
      }
    }
  }
}
