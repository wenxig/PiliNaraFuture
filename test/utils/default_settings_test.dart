import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/common/widgets/image_grid/image_grid_view.dart';
import 'package:pilinarafuture/design/theme_option.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:pilinarafuture/settings/segments.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

void main() {
  setUpAll(() async {
    final directory = await Directory.systemTemp.createTemp('pili_defaults_');
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    Hive.init(directory.path);
    localBoxes.setting = await Hive.openBox('setting');
  });

  setUp(() async {
    await localBoxes.setting.clear();
  });

  test('an existing photo follows preference writes and restore', () async {
    final photo = ImageModel(
      width: 100,
      height: 100,
      url: 'image',
      liveUrl: 'motion',
    );
    await prefs.write(K.enableLivePhoto.to(true));
    expect(photo.isLivePhoto, isTrue);
    await prefs.write(K.enableLivePhoto.to(false));
    expect(photo.isLivePhoto, isFalse);
    await prefs.reset(K.enableLivePhoto);
    expect(photo.isLivePhoto, Pref.enableLivePhoto);
  });

  test(
    'theme storage preserves legacy order and tolerates invalid indices',
    () async {
      for (final (stored, expected) in const [
        (0, ThemeType.light),
        (1, ThemeType.dark),
        (2, ThemeType.system),
        (-1, ThemeType.system),
        (99, ThemeType.system),
      ]) {
        await localBoxes.setting.put(SettingBoxKey.themeMode, stored);
        expect(Pref.themeType, expected);
        expect(Pref.themeMode, expected.toThemeMode);
      }
    },
  );

  test(
    'applies defaults without persisting values in a fresh settings box',
    () {
      expect(Pref.autoPlayEnable, isTrue);
      expect(Pref.enableInAppPip, isFalse);
      expect(prefs.read(K.mergeDanmaku), isTrue);
      expect(Pref.horizontalScreen, isTrue);
      expect(Pref.autoExitFullscreen, isFalse);
      expect(Pref.dmChartSource.index, 1);
      expect(Pref.danmakuDuration, 12);
      expect(Pref.danmakuOpacity, 0.8);
      expect(Pref.danmakuShowArea, 1);
      expect(Pref.danmakuLineHeight, 1.2);
      expect(Pref.danmakuStrokeWidth, 1.32);
      expect(Pref.mineTabs.map((tab) => tab.index), [1, 0, 2]);
      expect(Pref.horizontalSeasonPanel, isTrue);
      expect(Pref.fullScreenMode, FullScreenMode.auto);
      expect(Pref.rcmdSources, [
        RcmdSource.app,
        RcmdSource.web,
        RcmdSource.desktop,
      ]);
      expect(prefs.segmentRules.map((rule) => rule.skip.index), [
        1,
        1,
        2,
        3,
        3,
        2,
        2,
        3,
        0,
        3,
        2,
        3,
        3, // AIGC 整片标记默认仅展示。
      ]);
      expect(NavigationBarType.defaultOrder.map((bar) => bar.index), [
        0,
        1,
        3,
        2,
      ]);
      expect(localBoxes.setting.isEmpty, isTrue);
    },
  );

  test(
    'preserves explicit settings, including legacy recommendation modes',
    () async {
      await localBoxes.setting.putAll({
        SettingBoxKey.autoPlayEnable: false,
        SettingBoxKey.enableInAppPip: true,
        SettingBoxKey.horizontalScreen: false,
        SettingBoxKey.showDmChart: false,
        SettingBoxKey.fullScreenMode: FullScreenMode.vertical.index,
        SettingBoxKey.blockSettings: [4],
        SettingBoxKey.rcmdMode: 1,
        SettingBoxKey.appRcmd: true,
      });
      expect(Pref.autoPlayEnable, isFalse);
      expect(Pref.enableInAppPip, isTrue);
      expect(Pref.horizontalScreen, isFalse);
      expect(Pref.dmChartSource.index, 0);
      expect(Pref.fullScreenMode, FullScreenMode.vertical);
      expect(prefs.segmentRules.take(2).map((rule) => rule.skip.index), [
        4,
        1,
      ]);
      expect(Pref.rcmdSources, [RcmdSource.web]);

      await localBoxes.setting.delete(SettingBoxKey.rcmdMode);
      expect(Pref.rcmdSources, [RcmdSource.app]);
      await localBoxes.setting.put(SettingBoxKey.rcmdSources, [
        'desktop',
        'web',
      ]);
      expect(Pref.rcmdSources, [RcmdSource.desktop, RcmdSource.web]);
    },
  );
}
