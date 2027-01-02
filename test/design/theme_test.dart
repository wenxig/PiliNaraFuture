import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/theme/controller.dart';
import 'package:pilinarafuture/design/theme/seeds.dart';
import 'package:pilinarafuture/design/theme/style.dart';
import 'package:pilinarafuture/http/web_theme.dart';

ThemePreferences options({bool dynamic = false, bool black = false}) => (
  seed: Colors.green,
  variant: .material,
  style: ThemeStyle(
    fontWeight: FontWeight.w500,
    latinFont: 'Latin',
    cjkFont: 'CJK',
    swipeBack: false,
    pureBlack: black,
  ),
  dynamicColor: dynamic,
  mode: .light,
);

void main() {
  test('stored seed indices and custom ARGB values share one decoder', () {
    expect(SeedPreset.values.length, 19);
    expect(const ThemeSeed(0).color.toARGB32(), 0xFF5CB67B);
    expect(const ThemeSeed(1).color.toARGB32(), 0xFFFF7299);
    for (final preset in SeedPreset.values) {
      final seed = ThemeSeed(preset.index);
      expect(seed.custom, isFalse);
      expect(seed.color, preset.color);
      expect(preset.label, isNot(startsWith('models.')));
    }
    for (final argb in [SeedPreset.values.length, 0xff223344, -1]) {
      final seed = ThemeSeed(argb);
      expect(seed.custom, isTrue);
      expect(seed.color, Color(argb));
    }
  });

  test('both themes share one snapshot and survive mode changes', () {
    var reads = 0, updates = 0;
    var black = false;
    final controller = ThemeController(
      read: () {
        reads++;
        return options(black: black);
      },
      loadSystemPalette: () async => null,
    )..addListener(() => updates++);
    addTearDown(controller.dispose);

    final light = controller.lightTheme;
    final dark = controller.darkTheme;
    expect(reads, 1);
    expect(light.useMaterial3, isTrue);
    expect(light.textTheme.bodyMedium!.fontWeight, FontWeight.w500);
    expect(light.textTheme.bodyMedium!.fontFamily, 'Latin');
    expect(light.textTheme.bodyMedium!.fontFamilyFallback, ['CJK']);
    expect(
      light.pageTransitionsTheme.builders[TargetPlatform.iOS],
      isA<ZoomPageTransitionsBuilder>(),
    );
    controller
      ..mode = .dark
      ..mode = .dark;
    expect(controller.theme, same(dark));
    expect(controller.lightTheme, same(light));
    expect(reads, 1);
    expect(updates, 1);

    black = true;
    controller.refresh();
    expect(controller.mode, ThemeMode.light);
    expect(reads, 2);
    expect(controller.lightTheme.scaffoldBackgroundColor, isNot(Colors.black));
    controller.mode = .dark;
    expect(controller.theme.scaffoldBackgroundColor, Colors.black);
    expect(updates, 3);
  });

  test(
    'system queries coalesce, retry and cannot re-enable a disabled palette',
    () async {
      var calls = 0;
      var dynamic = true;
      final gate = Completer<SystemPalette?>();
      final controller = ThemeController(
        read: () => options(dynamic: dynamic),
        loadSystemPalette: () async => ++calls == 1 ? null : gate.future,
      );
      addTearDown(controller.dispose);
      final original = controller.lightTheme.colorScheme;
      expect(await controller.prepareSystemPalette(), isFalse);
      final result = controller.prepareSystemPalette();
      expect(controller.prepareSystemPalette(), same(result));
      dynamic = false;
      final system = seedSchemes(Colors.red, .material);
      gate.complete((_) => system);
      expect(await result, isTrue);
      controller.refresh();
      expect(controller.lightTheme.colorScheme, original);
      dynamic = true;
      expect(await controller.prepareSystemPalette(), isTrue);
      controller.refresh();
      expect(controller.lightTheme.colorScheme.primary, system.light.primary);
      expect(controller.darkTheme.colorScheme.primary, system.dark.primary);
      expect(calls, 2);
    },
  );

  test('website theme flags keep the existing URL contract', () {
    expect(webThemeQuery(false), 'native.theme=1&night=0');
    expect(webThemeQuery(true), 'native.theme=2&night=1');
  });
}
