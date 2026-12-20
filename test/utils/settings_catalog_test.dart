import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/storage.dart';

void main() {
  setUpAll(() async {
    GStorage.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  setUp(() async {
    await GStorage.setting.clear();
  });
  test('deep groups preserve leaf identity', () {
    var n = const Node('leaf', 'settings.all', field: K.autoShortsMode);
    for (var i = 0; i < 1000; i++) {
      n = Node('g$i', 'settings.all', children: [n]);
    }
    expect(catalogEntries([n]).single.$1.field, K.autoShortsMode);
  });
  test('defaults and committed updates', () async {
    final changes = StreamIterator(prefs.watch(K.autoShortsMode));
    await changes.moveNext();
    expect(changes.current, false);
    expect(GStorage.setting.isEmpty, true);
    await prefs.write(K.autoShortsMode.to(true));
    await changes.moveNext();
    expect(changes.current, true);
    await prefs.reset(K.autoShortsMode);
    await changes.moveNext();
    expect(changes.current, false);
    await changes.cancel();
  });
  test('nested writes and reset preserve sibling settings', () async {
    await GStorage.setting.put('articleReadingSettings', {
      'fontFamily': 'custom',
    });
    await prefs.writeAll([
      K.articleFontSize.to(19),
      K.articleLineHeight.to(1.7),
    ]);
    expect(prefs.read(K.articleFontSize), 19);
    await prefs.reset(K.articleFontSize);
    expect(prefs.read(K.articleFontSize), 17);
    expect(prefs.read(K.articleLineHeight), 1.7);
    expect(
      GStorage.setting.get('articleReadingSettings')['fontFamily'],
      'custom',
    );
    expect(() => K.articleFontSize.to(42), throwsArgumentError);
  });
  testWidgets('search, toggle and reset', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CatalogPage()));
    await tester.enterText(find.byType(TextField), '视频自动进入 Shorts');
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(prefs.read(K.autoShortsMode), true);
    await tester.tap(find.byIcon(Icons.restore));
    await tester.pumpAndSettle();
    expect(prefs.modified(K.autoShortsMode), false);
  });
}
