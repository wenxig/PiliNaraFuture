import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/settings/segments.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

void main() {
  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('sponsor_block_server');
    Hive.init(directory.path);
    localBoxes.setting = await Hive.openBox('setting');
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'fresh installs and saved retired addresses use the current server',
    () async {
      expect(prefs.blockServer, 'https://bsb.wuyuan.dev');
      for (final retired in ['https://www.bsbsb.top', 'https://bsbsb.top/']) {
        await localBoxes.setting.put(SettingBoxKey.blockServer, retired);
        expect(prefs.blockServer, HttpString.sponsorBlockBaseUrl);
      }
    },
  );

  test(
    'custom server paths survive upgrades and reset restores the default',
    () async {
      await localBoxes.setting.put(
        SettingBoxKey.blockServer,
        'https://example.org/bsb/',
      );
      expect(prefs.blockServer, 'https://example.org/bsb');
      await localBoxes.setting.delete(SettingBoxKey.blockServer);
      expect(prefs.blockServer, HttpString.sponsorBlockBaseUrl);
    },
  );
}
