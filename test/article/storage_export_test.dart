import 'dart:convert';
import 'dart:typed_data';

import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/default_settings.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.video = await Hive.openBox('video', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
  });

  setUp(() async {
    await localBoxes.setting.clear();
    await localBoxes.video.clear();
    await localBoxes.localCache.clear();
  });

  tearDownAll(() async {
    await localBoxes.setting.close();
    await localBoxes.video.close();
    await localBoxes.localCache.close();
  });

  test(
    'exports voice selections but excludes generated voice catalogs',
    () async {
      final selection = {'provider': 'qwen', 'qwenVoice': 'longzhe_v3.1'};
      final catalog = List.generate(1000, (i) => {'id': 'voice-$i'});
      await localBoxes.setting.put('articleSpeechSettings', selection);
      await localBoxes.setting.put(SettingBoxKey.articleSpeechQwenCatalog, {
        'voices': catalog,
      });
      await localBoxes.setting.put(
        SettingBoxKey.articleSpeechMicrosoftDemoCatalog,
        catalog,
      );
      await localBoxes.video.put('volume', 75);
      await localBoxes.localCache.put('blackMids', [1, 2]);

      final data =
          jsonDecode(appStorage.exportAllSettings()) as Map<String, dynamic>;
      final settings = data['setting'] as Map<String, dynamic>;
      expect(settings['articleSpeechSettings'], selection);
      expect(settings, isNot(contains(SettingBoxKey.articleSpeechQwenCatalog)));
      expect(
        settings,
        isNot(contains(SettingBoxKey.articleSpeechMicrosoftDemoCatalog)),
      );
      expect((data['video'] as Map)['volume'], 75);
      expect((data['localCache'] as Map)['blackMids'], [1, 2]);
      expect(
        localBoxes.setting.get(SettingBoxKey.articleSpeechQwenCatalog),
        isNotNull,
      );
      expect(
        localBoxes.setting.get(SettingBoxKey.articleSpeechMicrosoftDemoCatalog),
        isNotNull,
      );
    },
  );

  test(
    'bundled defaults and exported settings pass the same validator',
    () async {
      await DefaultSettings.apply();
      expect(localBoxes.setting.get('autoPlayEnable'), true);
      final backup = appStorage.exportAllSettings();
      await localBoxes.setting.clear();
      await appStorage.importAllSettings(backup);
      expect(localBoxes.setting.get('autoPlayEnable'), true);
    },
  );
  test('rejects invalid scalar and list enum encodings before writes', () {
    for (final fields in [
      {'themeMode': 99},
      {
        'preferCodecs': ['missing'],
      },
      {
        'blockSettings': [0, -1],
      },
    ]) {
      expect(
        () => appStorage.prepareSettingsImport({'setting': fields}),
        throwsFormatException,
        reason: fields.keys.single,
      );
      expect(localBoxes.setting.isEmpty, isTrue);
    }
  });

  test('invalid video values reject the whole restore', () async {
    await localBoxes.setting.put('autoPlayEnable', true);
    await expectLater(
      appStorage.importAllJsonSettings({
        'setting': {'autoPlayEnable': false},
        'video': {'volume': 'bad'},
      }),
      throwsFormatException,
    );
    expect(localBoxes.setting.get('autoPlayEnable'), true);
  });

  test('imports old backups without restoring cached catalogs', () async {
    await appStorage.importAllJsonSettings({
      'setting': {
        'articleSpeechSettings': {
          'provider': 'microsoftDemo',
          'microsoftVoice': 'zh-CN-YunjianNeural',
        },
        SettingBoxKey.articleSpeechQwenCatalog: {
          'voices': [
            {'id': 'stale'},
          ],
        },
        SettingBoxKey.articleSpeechMicrosoftDemoCatalog: [
          {'id': 'stale'},
        ],
      },
      'video': {'volume': 50},
    });
    expect(
      localBoxes.setting.get('articleSpeechSettings')['microsoftVoice'],
      'zh-CN-YunjianNeural',
    );
    expect(
      localBoxes.setting.containsKey(SettingBoxKey.articleSpeechQwenCatalog),
      isFalse,
    );
    expect(
      localBoxes.setting.containsKey(
        SettingBoxKey.articleSpeechMicrosoftDemoCatalog,
      ),
      isFalse,
    );
    expect(localBoxes.video.get('volume'), 50);
  });

  test(
    'preview checks changes, merge, replacement and stale snapshots',
    () async {
      await localBoxes.setting.put('autoPlayEnable', true);
      await localBoxes.setting.put('articleSpeechSettings', {
        'systemLocale': 'zh-CN',
      });
      final input = {
        'setting': {
          'articleSpeechSettings': {
            'rate': 1.5,
            'qwenKey': 'secret',
            'credentials': {'qwenKey': 'secret'},
          },
          'aiApiKey': 'secret',
        },
      };
      final preview = appStorage.prepareSettingsImport(input);
      expect(preview.resets, contains('autoPlayEnable'));
      expect(preview.skipped, 1);
      await preview.apply(merge: true);
      expect(localBoxes.setting.get('autoPlayEnable'), true);
      expect(appStorage.exportAllSettings(), isNot(contains('secret')));
      expect(localBoxes.setting.get('articleSpeechSettings'), {
        'systemLocale': 'zh-CN',
        'rate': 1.5,
      });
      await expectLater(preview.apply(merge: false), throwsStateError);
      await appStorage.prepareSettingsImport(input).apply(merge: false);
      expect(localBoxes.setting.containsKey('autoPlayEnable'), false);
      expect(
        () => appStorage.prepareSettingsImport({
          'setting': {
            'articleSpeechSettings': {'rate': 'bad'},
          },
        }),
        throwsFormatException,
      );
    },
  );
}
