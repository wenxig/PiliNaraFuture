import 'package:pilinarafuture/design/theme_option.dart';
import 'package:material_ui/material_ui.dart' show Color;
import 'package:pilinarafuture/design/theme/controller.dart';
import 'package:pilinarafuture/design/theme/style.dart';
import 'package:pilinarafuture/design/theme_color_type.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart';
import 'package:pilinarafuture/platform/palette.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

final appTheme = ThemeController(
  loadSystemPalette: readSystemPalette,
  read: () {
    final indexOrColor = Pref.customColor;
    return (
      mode: Pref.themeMode,
      seed:
          colorThemeTypes.elementAtOrNull(indexOrColor)?.color ??
          Color(indexOrColor),
      variant: Pref.schemeVariant,
      dynamicColor: Pref.dynamicColor,
      style: ThemeStyle(
        fontWeight: Pref.appFontWeight,
        latinFont: Pref.latinFontFamily,
        cjkFont: Pref.cjkFontFamily,
        appFont: Pref.appFont,
        predictiveBack: Pref.enablePredictiveBack,
        swipeBack: Pref.enableSwipeBack,
        pureBlack: Pref.isPureBlackTheme,
      ),
    );
  },
);

ThemeType get activeTheme =>
    ThemeType.values.firstWhere((t) => t.toThemeMode == appTheme.mode);
ThemeType get nextTheme =>
    ThemeType.values[(activeTheme.index + 1) % ThemeType.values.length];

void selectTheme(ThemeType value) {
  prefs.write(K.themeMode.to(value.index));
  appTheme.mode = value.toThemeMode;
}
