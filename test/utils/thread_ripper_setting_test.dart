import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

void main() {
  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp(
      'pili_thread_ripper_setting_test',
    );
    Hive.init(tempDir.path);
    localBoxes.setting = await Hive.openBox('test_setting_thread_ripper');
  });

  tearDownAll(() async {
    await Hive.deleteBoxFromDisk('test_setting_thread_ripper');
  });

  group('Thread Ripper setting', () {
    test('storage key constant', () {
      expect(SettingBoxKey.enableThreadRipper, 'enableThreadRipper');
    });

    test('defaults to ON on a fresh box', () {
      expect(prefs.read(K.enableThreadRipper), isTrue);
    });

    test('written value round-trips', () async {
      await prefs.write(K.enableThreadRipper.to(true));
      expect(prefs.read(K.enableThreadRipper), isTrue);
      await prefs.write(K.enableThreadRipper.to(false));
      expect(prefs.read(K.enableThreadRipper), isFalse);
    });
  });
}
