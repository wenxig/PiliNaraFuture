import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/settings/restore.dart';
import 'package:pilinarafuture/settings/buffered_box.dart';

void main() {
  setUpAll(() async {
    final dir = await Directory.systemTemp.createTemp('settings_restore_');
    Hive.init(dir.path);
    GStorage.setting = await Hive.openBox('setting');
    GStorage.video = await Hive.openBox('video');
    GStorage.localCache = await Hive.openBox('localCache');
    addTearDown(() async {
      await Hive.close();
      await dir.delete(recursive: true);
    });
  });
  test(
    'restore by schema excludes secrets and preserves unknown local keys',
    () async {
      await GStorage.setting.putAll({
        'autoShortsMode': true,
        'aiApiKey': 'secret',
        'unregistered': 'local',
      });
      await GStorage.video.put('playSpeedDefault', 1.5);
      final backup = GStorage.exportAllSettings();
      expect(backup, isNot(contains('secret')));
      expect(backup, isNot(contains('unregistered')));
      await GStorage.setting.put('autoShortsMode', false);
      await GStorage.importAllSettings(backup);
      expect(GStorage.setting.get('autoShortsMode'), true);
      expect(GStorage.setting.get('aiApiKey'), 'secret');
      expect(GStorage.setting.get('unregistered'), 'local');
      expect(GStorage.video.get('playSpeedDefault'), 1.5);
      final invalid = jsonDecode(backup) as Map<String, dynamic>;
      invalid['setting']['autoShortsMode'] = 1;
      await expectLater(
        GStorage.importAllJsonSettings(invalid),
        throwsFormatException,
      );
      expect(GStorage.setting.get('autoShortsMode'), true);
    },
  );
  test('interrupted restore is rolled back on reopening journal', () async {
    final journal = await Hive.openBox('settingsRestore');
    await journal.put('pending', {
      'setting': {'autoShortsMode': false, 'newValue': null},
      'video': {'playSpeedDefault': 2.0},
    });
    await journal.close();
    await GStorage.setting.putAll({'autoShortsMode': true, 'newValue': 1});
    final batch = RestoreBatch({
      'setting': GStorage.setting,
      'video': GStorage.video,
    }, await Hive.openBox('settingsRestore'));
    await batch.recover();
    await batch.recover();
    expect(GStorage.setting.get('autoShortsMode'), false);
    expect(GStorage.setting.containsKey('newValue'), false);
    expect(GStorage.video.get('playSpeedDefault'), 2.0);
  });

  test('observers only see committed cross-box changes', () async {
    final raw = await Hive.openBox('first');
    final second = await Hive.openBox('second');
    await raw.put('a', 1);
    await second.put('b', 2);
    final first = BufferedBox(raw);
    final other = BufferedBox(second);
    final journal = await Hive.openBox('testJournal');
    final batch = RestoreBatch({'first': first, 'second': other}, journal);
    final during = <Object?>[];
    final after = <Object?>[];
    final low = raw.watch().listen((_) {
      during.addAll([first.get('a'), other.get('b')]);
    });
    final high = first.watch().listen((_) {
      after.addAll([first.get('a'), other.get('b'), journal.get('pending')]);
    });
    await batch.commit(
      () => {
        'first': {'a': 3},
        'second': {'b': 4},
      },
    );
    await Future<void>.delayed(Duration.zero);
    expect(during, [1, 2]);
    expect(after, [3, 4, null]);
    await low.cancel();
    await high.cancel();
    await first.close();
    await other.close();
  });
}
