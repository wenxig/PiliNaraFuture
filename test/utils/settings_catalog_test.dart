import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/pages/setting/widgets/switch_item.dart';
import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';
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
    expect(prefs.read(K.subtitleFontScale), 1.26);
    expect(K.subtitleStrokeWidth.decode(1.26), 1.3);
    expect(K.subtitleStrokeWidth.to(1.15).value, 1.2);
    expect(K.subtitleBgOpacity.decode(1.07), K.subtitleBgOpacity.initial);
    expect(K.subtitleFontScaleFS.decode(-1), K.subtitleFontScaleFS.initial);
    await prefs.write(K.subtitleFontScale.to(1.15));
    expect(localBoxes.setting.get('subtitleFontScale'), 1.15);
    expect(() => K.subtitleFontScale.to(2.51), throwsArgumentError);
    expect(K.subtitleBgOpacity.to(0.67).value, 0.67);
    expect(K.articleLineHeight.to(1.55).value, 1.55);
    expect(K.articleFontSize.format(17.2), '17');
    expect(K.playSpeedDefault.to(1.25).value, 1.25);
  });

  testWidgets(
    'subtitle slider preserves player percent steps in preview and storage',
    (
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
      expect(slider.divisions, 200);
      expect(slider.label, '1.00');
      slider.onChanged!(1.3100000000000003);
      await tester.pump();
      expect(tester.widget<Slider>(find.byType(Slider)).label, '1.31');
      await tester.pumpWidget(const SizedBox());
    },
  );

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
  test('a query matches multiple labels in either order and refreshes only dynamic hints', () {
    var current = 'download folder';
    var calls = 0;
    final index = SettingsIndex<int>()
      ..add(1, '完整 弹幕', 'Video Settings')
      ..add(
        2,
        '缓存',
        '本机',
        extra: () {
          calls++;
          return current;
        },
      );
    expect(index.matching('  VIDEO  弹幕  '), [1]);
    expect(index.matching('  缓存  本机'), [2]);
    expect(calls, 1);
    expect(index.matching('  Folder  本机'), [2]);
    current = 'saved videos';
    expect(index.matching('folder'), isEmpty);
    expect(index.matching('本机   SAVED'), [2]);
  });

  testWidgets(
    'saving an inherited value controls membership and reset even when the value is unchanged',
    (tester) async {
      const group = Node(
        'parent',
        'section',
        children: [
          Node('child', 'row', field: K.dynamicsWaterfallFlow),
        ],
      );
      await tester.pumpWidget(
        const MaterialApp(home: CatalogPage(group: group)),
      );
      const field = K.dynamicsWaterfallFlow;
      final initial = prefs.read(field);
      await tester.tap(find.byType(FilterChip));
      await tester.pumpAndSettle();
      expect(find.text(tr('settings.empty')), findsOneWidget);
      await prefs.write(field.to(initial));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.restore), findsOneWidget);
      expect(tester.widget<Switch>(find.byType(Switch)).value, initial);
      await tester.tap(find.byIcon(Icons.restore));
      await tester.pumpAndSettle();
      expect(prefs.contains(field), isFalse);
      expect(find.text(tr('settings.empty')), findsOneWidget);
      await tester.tap(find.byType(FilterChip));
      await tester.pumpAndSettle();
      await prefs.write(field.to(initial));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.restore), findsOneWidget);
      await prefs.reset(field);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.restore), findsNothing);
      expect(tester.widget<Switch>(find.byType(Switch)).value, initial);
    },
  );

  testWidgets(
    'an unrelated write leaves the group and matching controls intact',
    (tester) async {
      const group = Node(
        'test',
        'parent',
        children: [
          Node(
            'child',
            'Custom toggle',
            field: K.autoShortsMode,
            description: 'video description',
          ),
          Node(
            'second',
            'video mode',
            field: K.blockTrack,
            enabledBy: K.blockToast,
          ),
        ],
      );
      await tester.pumpWidget(
        const MaterialApp(home: CatalogPage(group: group)),
      );
      await tester.enterText(find.byType(TextField), 'Video   CUSTOM');
      await tester.pumpAndSettle();
      final before = tester.widget<Switch>(find.byType(Switch));
      await prefs.write(K.blockTrack.to(true));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)), same(before));
      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(find.byType(Switch), findsNWidgets(2));
      final dependent = find.byKey(const ValueKey('second'));
      final transition = find.descendant(
        of: dependent,
        matching: find.byType(AnimatedOpacity),
      );
      double opacity() =>
          tester.widget<AnimatedOpacity>(transition.first).opacity;
      expect(opacity(), 1);
      await prefs.write(K.blockToast.to(false));
      await tester.pumpAndSettle();
      expect(opacity(), .45);
      await tester.tap(
        find.descendant(of: dependent, matching: find.byType(Switch)),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(prefs.read(K.blockTrack), isTrue);
      await prefs.reset(K.blockToast);
      await tester.pumpAndSettle();
      expect(opacity(), 1);
    },
  );

  testWidgets(
    'compact catalog keeps action, reset, title and switch reachable at 200 percent',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(272, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await prefs.write(K.autoShortsMode.to(true));
      const group = Node(
        'small',
        'group',
        children: [
          Node(
            'field',
            'title',
            description: 'description',
            icon: Icons.sunny,
            field: K.autoShortsMode,
          ),
        ],
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: CatalogPage(group: group),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FilterChip), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(prefs.read(K.autoShortsMode), isFalse);
      await tester.tap(find.byIcon(Icons.restore));
      await tester.pumpAndSettle();
      expect(prefs.contains(K.autoShortsMode), isFalse);
    },
  );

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
