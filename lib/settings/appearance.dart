import 'package:pilinarafuture/design/theme/controller.dart';
import 'package:pilinarafuture/design/theme/seeds.dart';
import 'package:pilinarafuture/design/theme/style.dart';
import 'package:pilinarafuture/design/theme_option.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart';
import 'package:pilinarafuture/platform/palette.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/visuals.dart';

final appTheme = ThemeController(
  loadSystemPalette: readSystemPalette,
  read: () {
    return (
      mode: prefs.themeMode,
      seed: ThemeSeed(prefs.read(K.customColor)).color,
      variant: prefs.schemeVariant,
      dynamicColor: prefs.dynamicColor,
      style: ThemeStyle(
        fontWeight: prefs.appFontWeight,
        latinFont: prefs.stored(K.latinFontFamily),
        cjkFont: prefs.stored(K.cjkFontFamily),
        appFont: prefs.stored(K.appFont),
        pageMotion: prefs.pageTransition,
        predictiveBack: prefs.read(K.enablePredictiveBack),
        swipeBack: prefs.read(K.enableSwipeBack),
        pureBlack: prefs.read(K.isPureBlackTheme),
      ),
    );
  },
);

ThemeType get activeTheme =>
    ThemeType.values.firstWhere((t) => t.toThemeMode == appTheme.mode);
ThemeType get nextTheme =>
    ThemeType.values[(activeTheme.index + 1) % ThemeType.values.length];

void selectTheme(ThemeType value) {
  prefs.write(K.themeMode.select(value));
  appTheme.mode = value.toThemeMode;
}
