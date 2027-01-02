import 'package:canvas_danmaku/canvas_danmaku.dart';

import 'package:pilinarafuture/models/common/danmaku/danmaku_font_sync_mode.dart';
import 'package:pilinarafuture/settings/chat_overlay.dart';
import 'package:pilinarafuture/settings/fonts.dart';
import 'package:pilinarafuture/settings/settings.dart';

abstract final class DanmakuOptions {
  static final Set<int> blockTypes = prefs.danmakuBlockType;
  static bool blockColorful = blockTypes.contains(6);

  static int danmakuWeight = prefs.read(K.danmakuWeight);
  static bool danmakuFilterEnabled = prefs.read(K.danmakuFilterEnabled);
  static bool enableSmallDanmaku = prefs.read(K.enableSmallDanmaku);
  static double danmakuFontScaleFS = prefs.danmakuFontScaleFS;
  static double danmakuFontScale = prefs.danmakuFontScale;
  static int danmakuFontWeight = prefs.danmakuFontWeight;
  static double danmakuShowArea = prefs.read(K.danmakuShowArea);
  static double danmakuDuration = prefs.read(K.danmakuDuration);
  static double danmakuStaticDuration = prefs.read(K.danmakuStaticDuration);
  static double danmakuStrokeWidth = prefs.danmakuStrokeWidth;
  static bool danmakuFixedV = prefs.read(K.danmakuFixedV);
  static bool danmakuStatic2Scroll = prefs.read(K.danmakuStatic2Scroll);
  static bool danmakuMassiveMode = prefs.read(K.danmakuMassiveMode);
  static double danmakuLineHeight = prefs.read(K.danmakuLineHeight);

  static bool get sameFontScale => danmakuFontScale == danmakuFontScaleFS;

  static DanmakuOption get({
    required bool notFullscreen,
    double speed = 1.0,
  }) {
    String? fontFamily;
    if (!prefs.read(K.enableCustomDanmakuFont) ||
        prefs.danmakuFontSyncMode == DanmakuFontSyncMode.system) {
      fontFamily = null;
    } else if (prefs.danmakuFontSyncMode == DanmakuFontSyncMode.global) {
      fontFamily = prefs.stored(K.appFont);
    } else {
      fontFamily = prefs.customDanmakuFontFamily;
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
      prefs.saveDanmakuFilterEnabled(danmakuFilterEnabled);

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
