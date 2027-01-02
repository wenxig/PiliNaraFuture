import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/app/playback.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_view.dart';
import 'package:pilinarafuture/design/theme_option.dart';
import 'package:pilinarafuture/models/common/dm_chart_source.dart';
import 'package:pilinarafuture/models/common/mine_tab_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/models/common/super_resolution_type.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:pilinarafuture/settings/chat_overlay.dart';
import 'package:pilinarafuture/settings/controls.dart';
import 'package:pilinarafuture/settings/display.dart';
import 'package:pilinarafuture/settings/navigation.dart';
import 'package:pilinarafuture/settings/playback.dart';
import 'package:pilinarafuture/settings/recommendations.dart';
import 'package:pilinarafuture/settings/replies.dart';
import 'package:pilinarafuture/settings/segments.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/visuals.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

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

  test(
    'virtual Android uses software unless the switch or decoder is explicit',
    () async {
      final android = Settings(localBoxes, android: true);
      final desktop = Settings(localBoxes, android: false);
      final hardware = Settings(localBoxes, android: true);
      await configureAndroidPlayback(android, isPhysical: () async => false);
      await configureAndroidPlayback(hardware, isPhysical: () async => true);
      await configureAndroidPlayback(
        desktop,
        isPhysical: () async => throw StateError('unexpected probe'),
      );
      expect(hardware.read(K.enableHA), isTrue);
      expect(desktop.read(K.enableHA), isTrue);
      expect(android.videoDecoder, isNull);
      expect(android.secondaryVideoDecoder, isNull);
      expect(localBoxes.setting.isEmpty, isTrue);

      final received = <bool>[];
      final watch = android.watch(K.enableHA).listen(received.add);
      addTearDown(watch.cancel);
      await Future<void>.delayed(Duration.zero);
      await android.write(K.hardwareDecoding.to('mediacodec-copy'));
      expect(android.videoDecoder, 'mediacodec-copy');
      expect(android.secondaryVideoDecoder, 'mediacodec-copy');
      await android.write(K.enableHA.to(false));
      await android.write(K.hardwareDecoding.to('auto-safe'));
      expect(android.videoDecoder, isNull);
      await android.write(K.enableHA.clear);
      expect(android.videoDecoder, 'auto-safe');
      await android.write(K.hardwareDecoding.clear);
      expect(android.videoDecoder, isNull);
      await android.write(K.enableHA.to(true));
      expect(android.secondaryVideoDecoder, 'auto-safe');
      await Future<void>.delayed(Duration.zero);
      expect(received, [false, true, false, true, false, true]);
    },
  );

  test(
    'unavailable device information preserves the original default',
    () async {
      for (final error in [
        MissingPluginException(),
        PlatformException(code: 'not_ready'),
      ]) {
        final settings = Settings(localBoxes, android: true);
        await configureAndroidPlayback(
          settings,
          isPhysical: () async => throw error,
        );
        expect(settings.read(K.enableHA), isTrue);
        expect(settings.secondaryVideoDecoder, 'auto-safe');
      }
      expect(localBoxes.setting.isEmpty, isTrue);
    },
  );

  test(
    'auxiliary video respects decoder opt-out and an explicit choice',
    () async {
      final android = Settings(localBoxes, android: true);
      final desktop = Settings(localBoxes, android: false);
      expect(android.secondaryVideoDecoder, 'auto-safe');
      expect(desktop.secondaryVideoDecoder, 'auto');
      expect(localBoxes.setting.isEmpty, isTrue);
      await android.write(K.hardwareDecoding.to('mediacodec-copy'));
      expect(android.videoDecoder, 'mediacodec-copy');
      expect(android.secondaryVideoDecoder, android.videoDecoder);
      await android.write(K.enableHA.to(false));
      expect(android.secondaryVideoDecoder, isNull);
      expect(android.videoDecoder, isNull);
      expect(desktop.secondaryVideoDecoder, isNull);
      await android.write(K.enableHA.to(true));
      expect(android.secondaryVideoDecoder, 'mediacodec-copy');
    },
  );

  test(
    'window geometry tolerates older ints, signed offsets and damaged pairs',
    () async {
      await localBoxes.setting.putAll({
        K.windowSize.address: [1200, 820],
        K.windowPosition.address: [-680, 45],
        K.dynamicDetailRatio.address: [55, 45],
      });
      expect(prefs.windowSize, const Size(1200, 820));
      expect(prefs.windowPosition, [-680.0, 45.0]);
      expect(prefs.dynamicDetailRatio, [55.0, 45.0]);
      for (final broken in [
        <Object?>[],
        [1],
        [1, 2, 3],
        [double.nan, 1],
        [5, double.infinity],
        ['a', 1],
      ]) {
        await localBoxes.setting.putAll({
          K.windowSize.address: broken,
          K.windowPosition.address: broken,
          K.dynamicDetailRatio.address: broken,
        });
        expect(prefs.windowSize, const Size(1180, 720));
        expect(prefs.windowPosition, isNull);
        expect(prefs.dynamicDetailRatio, [60, 40]);
      }
      await prefs.write(K.windowSize.to([-1, 0]));
      expect(prefs.windowSize, const Size(1180, 720));
    },
  );

  test(
    'legacy tab and font reads are side-effect free and favor current data',
    () async {
      await prefs.writeAll([
        K.mineCardSort.to([-1, 1, 1, 2, 90, 0]),
        K.appFontWeight.to(5),
      ]);
      final before = localBoxes.setting.toMap();
      expect(prefs.mineTabs, [
        MineTabType.favorite,
        MineTabType.later,
        MineTabType.history,
      ]);
      expect(prefs.appFontWeight, FontWeight.w600);
      expect(localBoxes.setting.toMap(), before);
      await prefs.writeAll([
        K.mineTabs.to([3]),
        K.appFontWeightV2.to(2),
      ]);
      expect(prefs.mineTabs, [MineTabType.sub]);
      expect(prefs.appFontWeight, FontWeight.w300);
      for (final invalid in [-1, 500]) {
        await localBoxes.setting.putAll({
          K.appFontWeightV2.address: invalid,
          K.dmChartSource.address: invalid,
          K.superResolutionType.address: invalid,
        });
        expect(() => K.dmChartSource.to(invalid), throwsArgumentError);
        expect(() => K.superResolutionType.to(invalid), throwsArgumentError);
        expect(prefs.appFontWeight, FontWeight.normal);
        expect(prefs.dmChartSource, DmChartSource.disabled);
        expect(prefs.superResolutionType, SuperResolutionType.disable);
      }
    },
  );

  test('one store resolves platform defaults per reader and round-trips typed choices', () async {
    final ios = Settings(
      localBoxes,
      device: (mobile: true, ios: true),
      android: false,
    );
    final desktop = Settings(
      localBoxes,
      device: (mobile: false, ios: false),
      android: false,
    );
    final android = Settings(
      localBoxes,
      device: (mobile: true, ios: false),
      android: true,
    );
    expect(ios.refreshDisplacement, 20);
    expect(desktop.refreshDisplacement, 40);
    expect(ios.dynamicColor, isFalse);
    expect(android.dynamicColor, isTrue);
    expect(ios.danmakuFontWeight, 5);
    expect(desktop.danmakuFontWeight, 6);
    expect(android.autosync, '30');
    expect(ios.autosync, '0');
    expect(localBoxes.setting.isEmpty, isTrue);
    await android.writeAll([
      K.biliSendCommAntifraud.to(true),
      K.themeMode.select(ThemeType.dark),
    ]);
    expect(ios.biliSendCommAntifraud, isFalse);
    expect(android.biliSendCommAntifraud, isTrue);
    expect(localBoxes.setting.get(K.themeMode.address), ThemeType.dark.index);
    expect(desktop.themeType, ThemeType.dark);
  });

  test('live and VOD keep separate caching and rewind semantics', () async {
    expect(prefs.initBuffer(2), {
      'cache': 'yes',
      'cache-secs': '32.000',
      'demuxer-hysteresis-secs': '21.333',
      'demuxer-max-bytes': '4194304',
      'demuxer-max-back-bytes': '4194304',
    });
    expect(prefs.initLiveBuffer(), {
      'cache': 'yes',
      'demuxer-max-bytes': '8388608',
      'demuxer-max-back-bytes': '0',
    });
    await prefs.writeAll([K.liveBufferSize.to(1), K.liveBufferSec.to(6)]);
    expect(prefs.initLiveBuffer(), {
      'cache': 'yes',
      'cache-secs': '6.000',
      'demuxer-hysteresis-secs': '4.000',
      'demuxer-max-bytes': '1048576',
      'demuxer-max-back-bytes': '0',
    });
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
    expect(photo.isLivePhoto, prefs.read(K.enableLivePhoto));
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
        expect(prefs.themeType, expected);
        expect(prefs.themeMode, expected.toThemeMode);
      }
    },
  );

  test(
    'applies defaults without persisting values in a fresh settings box',
    () {
      expect(prefs.read(K.autoPlayEnable), isTrue);
      expect(prefs.read(K.enableInAppPip), isFalse);
      expect(prefs.read(K.mergeDanmaku), isTrue);
      expect(prefs.read(K.horizontalScreen), isTrue);
      expect(prefs.read(K.enableAutoExit), isFalse);
      expect(prefs.dmChartSource.index, 1);
      expect(prefs.read(K.danmakuDuration), 12);
      expect(prefs.read(K.danmakuOpacity), 0.8);
      expect(prefs.read(K.danmakuShowArea), 1);
      expect(prefs.read(K.danmakuLineHeight), 1.2);
      expect(prefs.danmakuStrokeWidth, 1.32);
      expect(prefs.mineTabs.map((tab) => tab.index), [1, 0, 2]);
      expect(prefs.read(K.horizontalSeasonPanel), isTrue);
      expect(prefs.fullScreenMode, FullScreenMode.auto);
      expect(prefs.rcmdSources, [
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
      expect(prefs.read(K.autoPlayEnable), isFalse);
      expect(prefs.read(K.enableInAppPip), isTrue);
      expect(prefs.read(K.horizontalScreen), isFalse);
      expect(prefs.dmChartSource.index, 0);
      expect(prefs.fullScreenMode, FullScreenMode.vertical);
      expect(prefs.segmentRules.take(2).map((rule) => rule.skip.index), [
        4,
        1,
      ]);
      expect(prefs.rcmdSources, [RcmdSource.web]);

      await localBoxes.setting.delete(SettingBoxKey.rcmdMode);
      expect(prefs.rcmdSources, [RcmdSource.app]);
      await localBoxes.setting.put(SettingBoxKey.rcmdSources, [
        'desktop',
        'web',
      ]);
      expect(prefs.rcmdSources, [RcmdSource.desktop, RcmdSource.web]);
    },
  );
}
