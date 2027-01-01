import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/pages/setting/widgets/switch_item.dart';
import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  setUp(() async {
    await localBoxes.setting.clear();
  });
  test('typed switches keep device defaults and old storage names', () async {
    for (final device in [
      (mobile: true, ios: true),
      (mobile: true, ios: false),
      (mobile: false, ios: false),
    ]) {
      final settings = Settings(localBoxes, device: device);
      expect(settings.read(K.hideTopBar), device.mobile);
      expect(settings.read(K.hideBottomBar), device.mobile);
      expect(settings.read(K.showBatteryLevel), device.mobile);
      expect(settings.read(K.slideDismissReplyPage), device.ios);
      expect(settings.read(K.fullDanmaku), false);
    }
    expect(localBoxes.setting.isEmpty, true);
    final settings = Settings(localBoxes, device: (mobile: true, ios: true));
    await localBoxes.setting.putAll({
      'hideTabBar': false,
      'hideSearchBar': false,
      'showBatteryLevel': false,
      'slideDismissReplyPage': false,
      'fullDanmaku': true,
      'maxVolume': 3,
      'playerVolume': 175,
    });
    expect(settings.read(K.hideBottomBar), false);
    expect(settings.read(K.hideTopBar), false);
    expect(settings.read(K.slideDismissReplyPage), false);
    expect(settings.read(K.fullDanmaku), true);
    expect(settings.read(K.playerVolume), 175.0);
    expect(settings.read(K.maxVolume), 3.0);
    await settings.reset(K.hideTopBar);
    expect(settings.read(K.hideTopBar), true);
    expect(localBoxes.setting.containsKey('hideSearchBar'), false);
  });

  test(
    'unassigned waterfall layout follows horizontal mode until overridden',
    () async {
      final initial = prefs.read(K.horizontalScreen);
      final values = <bool>[];
      final events = <bool>[];
      final seen = StreamController<void>();
      final stop = prefs.observe({
        K.dynamicsWaterfallFlow: () =>
            values.add(prefs.read(K.dynamicsWaterfallFlow)),
      });
      final sub = prefs.watch(K.dynamicsWaterfallFlow).listen((value) {
        events.add(value);
        seen.add(null);
      });
      addTearDown(() async {
        stop();
        await sub.cancel();
        await seen.close();
      });
      final completions = StreamIterator(seen.stream);
      addTearDown(completions.cancel);
      expect(await completions.moveNext(), true);
      await prefs.write(K.horizontalScreen.to(!initial));
      expect(await completions.moveNext(), true);
      await prefs.write(K.dynamicsWaterfallFlow.to(!initial));
      await prefs.write(K.horizontalScreen.to(initial));
      expect(prefs.read(K.dynamicsWaterfallFlow), !initial);
      await prefs.reset(K.dynamicsWaterfallFlow);
      expect(await completions.moveNext(), true);
      expect(values, [!initial, initial]);
      expect(events, [initial, !initial, initial]);
    },
  );

  testWidgets('a recycled switch follows the new key and preserves inversion', (
    tester,
  ) async {
    final writes = <bool>[];
    Widget show(BoolKey key) => MaterialApp(
      home: Scaffold(
        body: SetSwitchItem(
          title: 'setting',
          field: key,
          inverted: true,
          onChanged: writes.add,
        ),
      ),
    );
    await tester.pumpWidget(show(K.horizontalScreen));
    await tester.pump();
    expect(
      tester.widget<Switch>(find.byType(Switch)).value,
      !prefs.read(K.horizontalScreen),
    );
    await tester.pumpWidget(show(K.fullDanmaku));
    await tester.pump();
    expect(tester.widget<Switch>(find.byType(Switch)).value, true);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(prefs.read(K.fullDanmaku), true);
    expect(writes, [true]);
    expect(tester.widget<Switch>(find.byType(Switch)).value, false);
    await tester.runAsync(() => prefs.reset(K.fullDanmaku));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, true);
  });

  test('precision applies to legacy reads and validated writes', () async {
    await localBoxes.setting.put('subtitleFontScale', 1.26);
    expect(prefs.read(K.subtitleFontScale), 1.3);
    await prefs.write(K.subtitleFontScale.to(1.15));
    expect(localBoxes.setting.get('subtitleFontScale'), 1.2);
    expect(() => K.subtitleFontScale.to(2.51), throwsArgumentError);
    expect(K.subtitleBgOpacity.to(0.67).value, 0.67);
    expect(K.articleLineHeight.to(1.55).value, 1.55);
    expect(K.articleFontSize.format(17.2), '17');
    expect(K.playSpeedDefault.to(1.25).value, 1.25);
  });

  testWidgets('subtitle slider uses tenths for steps and preview', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogTile(node: findSettingNode('subtitleFontScale')!),
        ),
      ),
    );
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.divisions, 20);
    expect(slider.label, '1.0');
    slider.onChanged!(1.3000000000000003);
    await tester.pump();
    expect(tester.widget<Slider>(find.byType(Slider)).label, '1.3');
    await tester.pumpWidget(const SizedBox());
  });

  test('typed domain storage preserves missing and explicit values', () async {
    expect(prefs.stored(K.quickFavId), isNull);
    await prefs.write(K.quickFavId.optional(0));
    expect(prefs.stored(K.quickFavId), 0);
    await prefs.write(K.quickFavId.optional(null));
    expect(localBoxes.setting.containsKey('quickFavId'), isFalse);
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
    expect(localBoxes.setting.isEmpty, true);
    await prefs.write(K.autoShortsMode.to(true));
    await changes.moveNext();
    expect(changes.current, true);
    await prefs.reset(K.autoShortsMode);
    await changes.moveNext();
    expect(changes.current, false);
    await changes.cancel();
  });
  test('nested writes and reset preserve sibling settings', () async {
    await localBoxes.setting.put('articleReadingSettings', {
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
      localBoxes.setting.get('articleReadingSettings')['fontFamily'],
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
