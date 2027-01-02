import 'package:dynamic_color/dynamic_color.dart' show DynamicColorPlugin;
import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/services.dart';
import 'package:material_color_utilities/palettes/core_palettes.dart';

import 'package:pilinarafuture/design/theme/controller.dart';
import 'package:pilinarafuture/design/theme/core_palettes.dart';

Future<SystemPalette?> readSystemPalette() async {
  try {
    final colors = await DynamicColorPlugin.getCorePalette();
    if (colors != null) {
      final palettes = CorePalettes(
        colors.primary,
        colors.secondary,
        colors.tertiary,
        colors.neutral,
        colors.neutralVariant,
      );
      final schemes = (
        light: palettes.toColorScheme(),
        dark: palettes.toColorScheme(brightness: .dark),
      );
      return (_) => schemes;
    }
  } on PlatformException {
    // Desktop embedders may only offer a system accent color.
  }
  try {
    final color = await DynamicColorPlugin.getAccentColor();
    if (color != null) {
      return (FlexSchemeVariant variant) => seedSchemes(color, variant);
    }
  } on PlatformException {
    return null;
  }
  return null;
}
