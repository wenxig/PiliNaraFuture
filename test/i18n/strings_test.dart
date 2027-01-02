import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/i18n/strings.dart';

class _CatalogBundle extends CachingAssetBundle {
  _CatalogBundle(this.json);

  String json;
  int loads = 0;

  @override
  Future<ByteData> load(String key) async {
    expect(key, chineseStringsAsset);
    loads++;
    final wrapped = utf8.encode('!$json!');
    return ByteData.sublistView(wrapped, 1, wrapped.length - 1);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'English covers every message and preserves positional arguments',
    () async {
      final zh =
          jsonDecode(await rootBundle.loadString(chineseStringsAsset)) as Map;
      final en =
          jsonDecode(await rootBundle.loadString(englishStringsAsset)) as Map;
      expect(en.keys, unorderedEquals(zh.keys));
      List<String> slots(String text) =>
          RegExp(r'\{\d+\}').allMatches(text).map((m) => m[0]!).toList()
            ..sort();
      for (final key in zh.keys) {
        expect((en[key] as String).trim(), isNotEmpty, reason: key.toString());
        expect(
          slots(en[key] as String),
          slots(zh[key] as String),
          reason: key.toString(),
        );
      }
    },
  );

  test('uses the first supported language and defaults to Chinese', () async {
    await loadAppStrings(const [
      Locale('fr'),
      Locale('en', 'GB'),
      Locale('zh'),
    ]);
    expect(appLocale, englishLocale);
    expect(tr('models.navigationBarType.home'), 'Home');
    await loadAppStrings(const [Locale('zh', 'TW'), Locale('en', 'US')]);
    expect(appLocale, chineseLocale);
    expect(tr('models.navigationBarType.home'), '首页');
    await loadAppStrings(const [Locale('en', 'US')]);
    expect(tr('models.navigationBarType.dynamics'), 'Feed');
    await loadAppStrings(const [Locale('de')]);
    expect(appLocale, chineseLocale);
    expect(tr('models.navigationBarType.home'), '首页');
  });

  test('reads the packaged Chinese JSON asset via the app loader', () async {
    final catalog = jsonDecode(
      await rootBundle.loadString(chineseStringsAsset),
    ) as Map<String, dynamic>;
    expect(catalog, isNotEmpty);
    await loadChineseStrings();
    final entry = catalog.entries.first;
    expect(tr(entry.key), entry.value);
  });

  test(
    'cache only successful catalogs, honor byte offsets and bundle eviction',
    () async {
      final bundle = _CatalogBundle('{');
      await loadAppStrings(const [englishLocale]);
      await expectLater(
        loadChineseStrings(bundle: bundle),
        throwsFormatException,
      );
      expect(appLocale, englishLocale);
      expect(tr('models.navigationBarType.home'), 'Home');

      bundle.json = '{"message":"你好🌏"}';
      await loadChineseStrings(bundle: bundle);
      expect(tr('message'), '你好🌏');
      bundle.json = '{"message":"新的内容"}';
      await loadChineseStrings(bundle: bundle);
      expect(tr('message'), '你好🌏');
      expect(bundle.loads, 2);
      bundle.evict(chineseStringsAsset);
      await loadChineseStrings(bundle: bundle);
      expect(tr('message'), '新的内容');
      expect(bundle.loads, 3);
    },
  );

  test('formats positional arguments, including repeats and null', () async {
    await loadChineseStrings(
      bundle: _CatalogBundle('{"profile":"{1}，{0}！{1}（{2}）"}'),
    );
    expect(tr('profile', ['欢迎', '小明', null]), '小明，欢迎！小明（null）');
    expect(tr('profile', ['{1}', '小明']), '小明，{1}！小明（{2}）');
    expect(tr('profile'), '{1}，{0}！{1}（{2}）');
    expect(tr('unknown.key'), 'unknown.key');
  });

  test('rejects invalid JSON and invalid or empty catalogs', () async {
    for (final json in ['{', '{}', '[]', '{"profile":42}', '{"name":null}']) {
      await expectLater(
        loadChineseStrings(bundle: _CatalogBundle(json)),
        throwsFormatException,
      );
    }
  });

  test(
    'does not replace literal braces, leading zeros or out of range slots',
    () async {
      await loadChineseStrings(
        bundle: _CatalogBundle('{"test":"{} {字} {01} {9} {0}"}'),
      );
      expect(tr('test', ['值']), '{} {字} {01} {9} 值');
    },
  );
}
