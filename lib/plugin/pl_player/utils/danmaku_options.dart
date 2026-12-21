import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/models/common/danmaku/danmaku_font_sync_mode.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';

abstract final class DanmakuOptions {
  static final Set<int> blockTypes = Pref.danmakuBlockType;
  static bool blockColorful = blockTypes.contains(6);

  static int danmakuWeight = Pref.danmakuWeight;
  static bool danmakuFilterEnabled = Pref.danmakuFilterEnabled;
  static bool enableSmallDanmaku = prefs.read(K.enableSmallDanmaku);
  static const smallFontSize = 18;
  static double danmakuFontScaleFS = Pref.danmakuFontScaleFS;
  static double danmakuFontScale = Pref.danmakuFontScale;
  static int danmakuFontWeight = Pref.danmakuFontWeight;
  static double danmakuShowArea = Pref.danmakuShowArea;
  static double danmakuDuration = Pref.danmakuDuration;
  static double danmakuStaticDuration = Pref.danmakuStaticDuration;
  static double danmakuStrokeWidth = Pref.danmakuStrokeWidth;
  static bool danmakuFixedV = Pref.danmakuFixedV;
  static bool danmakuStatic2Scroll = Pref.danmakuStatic2Scroll;
  static bool danmakuMassiveMode = Pref.danmakuMassiveMode;
  static double danmakuLineHeight = Pref.danmakuLineHeight;

  static bool get sameFontScale => danmakuFontScale == danmakuFontScaleFS;

  static DanmakuOption get({
    required bool notFullscreen,
    double speed = 1.0,
  }) {
    String? fontFamily;
    if (!Pref.enableCustomDanmakuFont ||
        Pref.danmakuFontSyncMode == DanmakuFontSyncMode.system) {
      fontFamily = null;
    } else if (Pref.danmakuFontSyncMode == DanmakuFontSyncMode.global) {
      fontFamily = Pref.appFont;
    } else {
      fontFamily = Pref.customDanmakuFontFamily;
    }

    return DanmakuOption(
      smallFontScale: enableSmallDanmaku ? 2 / 3 : 1,
      fontSize: 15 * (notFullscreen ? danmakuFontScale : danmakuFontScaleFS),
      fontWeight: danmakuFontWeight,
      area: danmakuShowArea,
      duration: danmakuDuration / speed,
      staticDuration: danmakuStaticDuration / speed,
      hideBottom: blockTypes.contains(4),
      hideScroll: blockTypes.contains(2),
      hideTop: blockTypes.contains(5),
      hideSpecial: blockTypes.contains(7),
      strokeWidth: danmakuStrokeWidth,
      fontFamily: fontFamily,
      scrollFixedVelocity: danmakuFixedV,
      massiveMode: danmakuMassiveMode,
      static2Scroll: danmakuStatic2Scroll,
      safeArea: true,
      lineHeight: danmakuLineHeight,
    );
  }

  static Future<void> saveFilterEnabled() =>
      Pref.saveDanmakuFilterEnabled(danmakuFilterEnabled);

  static Future<void> save(double danmakuOpacity) async {
    await saveFilterEnabled();
    await prefs.writeChanged([
      K.danmakuBlockType.to(blockTypes.toList()),
      K.danmakuShowArea.to(danmakuShowArea),
      K.enableSmallDanmaku.to(enableSmallDanmaku),
      K.danmakuFontScale.to(danmakuFontScale),
      K.danmakuFontScaleFS.to(danmakuFontScaleFS),
      K.danmakuDuration.to(danmakuDuration),
      K.danmakuStaticDuration.to(danmakuStaticDuration),
      K.danmakuStrokeWidth.to(danmakuStrokeWidth),
      K.danmakuFontWeight.to(danmakuFontWeight),
      K.danmakuLineHeight.to(danmakuLineHeight),
      K.danmakuMassiveMode.to(danmakuMassiveMode),
      K.danmakuStatic2Scroll.to(danmakuStatic2Scroll),
      K.danmakuFixedV.to(danmakuFixedV),
      K.danmakuWeight.to(danmakuWeight),
      K.danmakuOpacity.to(danmakuOpacity),
    ]);
  }
}
