import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/theme_option.dart';
import 'package:pilinarafuture/domain/page_motion.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart';
import 'package:pilinarafuture/settings/settings.dart';

extension VisualSettings on Settings {
  static const minTextScale = .85;

  static const maxTextScale = 1.6;

  static const minUiScale = .5;

  static const maxUiScale = 2.0;

  ThemeType get themeType => choice(K.themeMode, ThemeType.system);

  ThemeMode get themeMode => themeType.toThemeMode;

  FlexSchemeVariant get schemeVariant =>
      choice(K.schemeVariant, FlexSchemeVariant.material3Legacy);

  FontWeight get appFontWeight {
    final index = stored(K.appFontWeightV2) ?? stored(K.appFontWeight);
    return index == null || index < 0
        ? FontWeight.normal
        : FontWeight.values.elementAtOrNull(index) ?? FontWeight.normal;
  }

  bool get dynamicColor => !isIOS && (stored(K.dynamicColor) ?? true);

  double _scale(double value, double min, double max) =>
      value.isFinite && value >= min && value <= max ? value : 1.0;

  double get defaultTextScale =>
      _scale(read(K.defaultTextScale), minTextScale, maxTextScale);

  double get uiScale => _scale(read(K.uiScale), minUiScale, maxUiScale);

  PageMotion get pageTransition => choice(K.pageTransition, PageMotion.native);

  Color? get reduceLuxColor {
    final int? color = stored(K.reduceLuxColor);
    if (color != null && color != 0xFFFFFFFF) {
      return Color(color);
    }
    return null;
  }
}
