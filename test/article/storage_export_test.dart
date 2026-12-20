import 'dart:convert';
import 'dart:typed_data';

import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/default_settings.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    GStorage.video = await Hive.openBox('video', bytes: Uint8List(0));
    GStorage.localCache = await Hive.openBox('localCache', bytes: Uint8List(0));
  });

  setUp(() async {
    await GStorage.setting.clear();
    await GStorage.video.clear();
    await GStorage.localCache.clear();
  });

  tearDownAll(() async {
    await GStorage.setting.close();
    await GStorage.video.close();
    await GStorage.localCache.close();
  });

  test(
    'exports voice selections but excludes generated voice catalogs',
    () async {
      final selection = {'provider': 'qwen', 'qwenVoice': 'longzhe_v3.1'};
      final catalog = List.generate(1000, (i) => {'id': 'voice-$i'});
      await GStorage.setting.put('articleSpeechSettings', selection);
      await GStorage.setting.put(SettingBoxKey.articleSpeechQwenCatalog, {
        'voices': catalog,
      });
      await GStorage.setting.put(
        SettingBoxKey.articleSpeechMicrosoftDemoCatalog,
        catalog,
      );
      await GStorage.video.put('volume', 75);
      await GStorage.localCache.put('blackMids', [1, 2]);

      final data =
          jsonDecode(GStorage.exportAllSettings()) as Map<String, dynamic>;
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
        GStorage.setting.get(SettingBoxKey.articleSpeechQwenCatalog),
        isNotNull,
      );
      expect(
        GStorage.setting.get(SettingBoxKey.articleSpeechMicrosoftDemoCatalog),
        isNotNull,
      );
    },
  );

  test(
    'bundled defaults and exported settings pass the same validator',
    () async {
      await DefaultSettings.apply();
      expect(GStorage.setting.get('autoPlayEnable'), true);
      final backup = GStorage.exportAllSettings();
      await GStorage.setting.clear();
      await GStorage.importAllSettings(backup);
      expect(GStorage.setting.get('autoPlayEnable'), true);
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
        () => GStorage.prepareSettingsImport({'setting': fields}),
        throwsFormatException,
        reason: fields.keys.single,
      );
      expect(GStorage.setting.isEmpty, isTrue);
    }
  });

  test('invalid video values reject the whole restore', () async {
    await GStorage.setting.put('autoPlayEnable', true);
    await expectLater(
      GStorage.importAllJsonSettings({
        'setting': {'autoPlayEnable': false},
        'video': {'volume': 'bad'},
      }),
      throwsFormatException,
    );
    expect(GStorage.setting.get('autoPlayEnable'), true);
  });

  test('imports old backups without restoring cached catalogs', () async {
    await GStorage.importAllJsonSettings({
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
      GStorage.setting.get('articleSpeechSettings')['microsoftVoice'],
      'zh-CN-YunjianNeural',
    );
    expect(
      GStorage.setting.containsKey(SettingBoxKey.articleSpeechQwenCatalog),
      isFalse,
    );
    expect(
      GStorage.setting.containsKey(
        SettingBoxKey.articleSpeechMicrosoftDemoCatalog,
      ),
      isFalse,
    );
    expect(GStorage.video.get('volume'), 50);
  });

  test(
    'preview checks changes, merge, replacement and stale snapshots',
    () async {
      await GStorage.setting.put('autoPlayEnable', true);
      await GStorage.setting.put('articleSpeechSettings', {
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
      final preview = GStorage.prepareSettingsImport(input);
      expect(preview.resets, contains('autoPlayEnable'));
      expect(preview.skipped, 1);
      await preview.apply(merge: true);
      expect(GStorage.setting.get('autoPlayEnable'), true);
      expect(GStorage.exportAllSettings(), isNot(contains('secret')));
      expect(GStorage.setting.get('articleSpeechSettings'), {
        'systemLocale': 'zh-CN',
        'rate': 1.5,
      });
      await expectLater(preview.apply(merge: false), throwsStateError);
      await GStorage.prepareSettingsImport(input).apply(merge: false);
      expect(GStorage.setting.containsKey('autoPlayEnable'), false);
      expect(
        () => GStorage.prepareSettingsImport({
          'setting': {
            'articleSpeechSettings': {'rate': 'bad'},
          },
        }),
        throwsFormatException,
      );
    },
  );
}
