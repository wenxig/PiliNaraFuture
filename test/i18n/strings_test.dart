import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class _CatalogBundle extends CachingAssetBundle {
  _CatalogBundle(this.json);

  final String json;

  @override
  Future<ByteData> load(String key) async {
    expect(key, chineseStringsAsset);
    return ByteData.sublistView(utf8.encode(json));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reads the packaged Chinese JSON asset via the app loader', () async {
    final catalog = jsonDecode(
      await rootBundle.loadString(chineseStringsAsset),
    ) as Map<String, dynamic>;
    expect(catalog, isNotEmpty);
    await loadChineseStrings();
    final entry = catalog.entries.first;
    expect(tr(entry.key), entry.value);
  });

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
