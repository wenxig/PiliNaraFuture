import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/utils/settings_transfer.dart';

void main() {
  test('reads a legacy settings-only backup and strips credentials', () {
    final data = SettingsTransfer.normalize({
      'settings': {
        'appFontWeight': 4,
        'replyReplySortType': 1,
        'appRcmd': false,
        'aiApiKey': 'private',
        'aiApiProfiles': 'private',
        'webdavPassword': 'private',
      },
      'local_cache': {'historyPause': true},
    });
    expect(data.video, isNull);
    expect(data.localCache, {'historyPause': true});
    expect(data.settings, {
      'appFontWeightV2': 4,
      'reply2SortType': 1,
      'appRcmd': false,
      'rcmdMode': 1,
    });
  });

  test('round trips current settings with older aliases', () {
    final current = {
      'appFontWeightV2': 5,
      'reply2SortType': 1,
      'rcmdSources': ['app', 'web'],
      'aiApiKey': 'private',
      'aiApiProfiles': 'private',
    };
    final exported = SettingsTransfer.export(current, {'speed': 2}, {});
    final settings = exported['setting'] as Map;
    expect(settings, containsPair('appFontWeight', 5));
    expect(settings, containsPair('replyReplySortType', 1));
    expect(settings, containsPair('rcmdMode', 2));
    expect(settings, isNot(contains('aiApiKey')));
    expect(settings, isNot(contains('aiApiProfiles')));
    final data = SettingsTransfer.normalize(exported);
    expect(data.settings, containsPair('appFontWeightV2', 5));
    expect(data.video, {'speed': 2});
  });

  test('restoring roaming servers requires fresh token authorization', () {
    final settings = {
      'bangumiRegionServers': {'tw': 'https://example.org'},
      'bangumiAppAuth': true,
    };
    final backup = SettingsTransfer.export(settings, {}, {});
    expect(backup['setting'], isNot(contains('bangumiAppAuth')));
    for (final input in [
      backup,
      {'setting': settings},
    ]) {
      expect(
        SettingsTransfer.normalize(input).settings['bangumiAppAuth'],
        false,
      );
    }
  });

  test('PiliPlus 字重和扁平备份兼容且不带私有设置', () {
    final legacy = SettingsTransfer.normalize({'fontWeight': 6});
    expect(legacy.settings['appFontWeightV2'], 6);
    final backup = SettingsTransfer.forPiliPlus({
      'setting': {
        'appFontWeightV2': 4,
        'aiApiKey': 'private',
        'customRules': '[]',
      },
      'video': <String, dynamic>{},
      'localCache': <String, dynamic>{},
    });
    expect(backup['setting'], {'fontWeight': 4});
  });

  test('rejects invalid sections before they can be imported', () {
    expect(
      () => SettingsTransfer.normalize({'video': <String, dynamic>{}}),
      throwsFormatException,
    );
    expect(
      () => SettingsTransfer.normalize({
        'setting': <String, dynamic>{},
        'localCache': <Object?>[],
      }),
      throwsFormatException,
    );
  });
}
