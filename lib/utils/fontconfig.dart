import 'dart:ffi';

final class FcConfig extends Opaque {}

final class FcPattern extends Opaque {}

final class FcFontSet extends Struct {
  @Int()
  external int nfont;

  @Int()
  external int sfont;

  external Pointer<Pointer<FcPattern>> fonts;
}

/// The subset of fontconfig/fontconfig.h used for Linux font enumeration.
final class FontConfig {
  FontConfig(this._library);

  final DynamicLibrary _library;

  static const systemFontSet = 0; // FcSetSystem

  late final initLoadConfigAndFonts = _library
      .lookupFunction<
        Pointer<FcConfig> Function(),
        Pointer<FcConfig> Function()
      >('FcInitLoadConfigAndFonts');

  late final configDestroy = _library
      .lookupFunction<
        Void Function(Pointer<FcConfig>),
        void Function(Pointer<FcConfig>)
      >('FcConfigDestroy');

  late final configGetFonts = _library
      .lookupFunction<
        Pointer<FcFontSet> Function(Pointer<FcConfig>, UnsignedInt),
        Pointer<FcFontSet> Function(Pointer<FcConfig>, int)
      >('FcConfigGetFonts');

  late final patternGetString = _library
      .lookupFunction<
        UnsignedInt Function(
          Pointer<FcPattern>,
          Pointer<Char>,
          Int,
          Pointer<Pointer<UnsignedChar>>,
        ),
        int Function(
          Pointer<FcPattern>,
          Pointer<Char>,
          int,
          Pointer<Pointer<UnsignedChar>>,
        )
      >('FcPatternGetString');
}
