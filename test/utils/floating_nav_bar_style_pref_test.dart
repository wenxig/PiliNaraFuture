import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';
import 'package:pilinarafuture/settings/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

void main() {
  const boxName = 'test_setting_floating_nav_style';

  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp(
      'pili_floating_nav_style_test',
    );
    Hive.init(tempDir.path);
    localBoxes.setting = await Hive.openBox(boxName);
  });

  tearDownAll(() async {
    await Hive.deleteBoxFromDisk(boxName);
  });

  group('Stored floating nav bar style', () {
    test('storage key constant', () {
      expect(SettingBoxKey.floatingNavBarStyle, 'floatingNavBarStyle');
    });

    test('defaults to iconAndLabel on a fresh box', () {
      localBoxes.setting.delete(SettingBoxKey.floatingNavBarStyle);
      expect(prefs.floatingNavBarStyle, FloatingNavBarStyle.iconAndLabel);
    });

    test('written value round-trips', () async {
      await localBoxes.setting.put(
        SettingBoxKey.floatingNavBarStyle,
        FloatingNavBarStyle.labelOnly.index,
      );
      expect(prefs.floatingNavBarStyle, FloatingNavBarStyle.labelOnly);

      await localBoxes.setting.put(
        SettingBoxKey.floatingNavBarStyle,
        FloatingNavBarStyle.iconOnly.index,
      );
      expect(prefs.floatingNavBarStyle, FloatingNavBarStyle.iconOnly);
    });

    test('out-of-range index falls back to iconAndLabel', () async {
      await localBoxes.setting.put(SettingBoxKey.floatingNavBarStyle, 99);
      expect(prefs.floatingNavBarStyle, FloatingNavBarStyle.iconAndLabel);

      await localBoxes.setting.put(SettingBoxKey.floatingNavBarStyle, -1);
      expect(prefs.floatingNavBarStyle, FloatingNavBarStyle.iconAndLabel);
    });

    test('non-int value falls back to iconAndLabel', () async {
      await localBoxes.setting.put(SettingBoxKey.floatingNavBarStyle, 'bad');
      expect(prefs.floatingNavBarStyle, FloatingNavBarStyle.iconAndLabel);
    });
  });
}
