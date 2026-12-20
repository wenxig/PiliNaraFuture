import 'dart:async';

import 'package:pilinarafuture/router/location.dart';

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
  test('typed domain storage preserves missing and explicit values', () async {
    expect(prefs.stored(K.quickFavId), isNull);
    await K.quickFavId.setOrRemove(0);
    expect(prefs.stored(K.quickFavId), 0);
    await K.quickFavId.setOrRemove(null);
    expect(GStorage.setting.containsKey('quickFavId'), isFalse);
    final list = ['web'];
    await prefs.write(K.rcmdSources.to(list));
    list.add('app');
    expect(prefs.stored(K.rcmdSources), ['web']);
    await prefs.write(K.articleReadingSettings.to({'fontSize': 18}));
    expect(prefs.read(K.articleFontSize), 18);
  });
  test('deep groups preserve leaf identity', () {
    var n = const Node('leaf', 'settings.all', field: K.autoShortsMode);
    for (var i = 0; i < 1000; i++) {
      n = Node('g$i', 'settings.all', children: [n]);
    }
    expect(findSettingNode('leaf', [n])?.field, K.autoShortsMode);
    expect(catalogEntries([n]).single.$1.field, K.autoShortsMode);
  });
  test('stable settings links resolve without running actions', () {
    final uri = Uri.parse('/settings?node=clearCache');
    final route = parseLocation(uri);
    expect(locationOf(route), uri);
    expect(
      findSettingNode(route.params['node']!)?.action,
      SettingAction.clearCache,
    );
    expect(findSettingNode('missing'), isNull);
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
