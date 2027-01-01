import 'package:pilinarafuture/settings/settings.dart';

extension FontSettings on Settings {
  String? _nonEmpty(StoredKey<String> key) {
    final value = stored(key);
    return value == null || value.isEmpty ? null : value;
  }

  String? get customFontFamily => _nonEmpty(K.customFontFamily);

  String? get customFontName => _nonEmpty(K.customFontName);

  String? get customDanmakuFontFamily => _nonEmpty(K.customDanmakuFontFamily);

  String? get customDanmakuFontName => _nonEmpty(K.customDanmakuFontName);

  Map<String, String> get customAppFont => Map<String, String>.from(
    stored(K.customAppFont) ?? const <String, String>{},
  );

  Map<String, String> get customAppFontNames => Map<String, String>.from(
    stored(K.customAppFontNames) ?? const <String, String>{},
  );
}
