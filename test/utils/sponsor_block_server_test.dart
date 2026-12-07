import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

void main() {
  late Directory directory;

  setUpAll(() async {
    directory = await Directory.systemTemp.createTemp('sponsor_block_server');
    Hive.init(directory.path);
    GStorage.setting = await Hive.openBox('setting');
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test(
    'fresh installs and saved retired addresses use the current server',
    () async {
      expect(Pref.blockServer, 'https://bsb.wuyuan.dev');
      for (final retired in ['https://www.bsbsb.top', 'https://bsbsb.top/']) {
        await GStorage.setting.put(SettingBoxKey.blockServer, retired);
        expect(Pref.blockServer, HttpString.sponsorBlockBaseUrl);
      }
    },
  );

  test(
    'custom server paths survive upgrades and reset restores the default',
    () async {
      await GStorage.setting.put(
        SettingBoxKey.blockServer,
        'https://example.org/bsb/',
      );
      expect(Pref.blockServer, 'https://example.org/bsb');
      await GStorage.setting.delete(SettingBoxKey.blockServer);
      expect(Pref.blockServer, HttpString.sponsorBlockBaseUrl);
    },
  );
}
