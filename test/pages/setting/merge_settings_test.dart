import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/danmaku/presentation/merge_settings.dart';
import 'package:pilinarafuture/settings/danmaku_merge.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  setUp(() => localBoxes.setting.clear());

  test(
    'style is a stable snapshot and preserves the rounded Pakku baseline',
    () async {
      DanmakuMergeOptions read() => DanmakuMergePreferences.read(prefs);
      final first = read();
      expect(read(), first);
      expect(read().rules.hashCode, first.rules.hashCode);
      expect(first.style.displayCount(1), isNull);
      expect(first.style.displayCount(2), 2);
      expect(first.style.fontScaleFor(7), 1);
      expect(first.style.fontScaleFor(49), 2);
      expect(
        first.style.fontScaleFor(10),
        (15 * (log(10) / log(7))).round() / 15,
      );
      await prefs.writeAll([
        K.danmakuEnlarge.to(false),
        K.mergeDanmakuMarkThreshold.to(12),
      ]);
      final next = read();
      expect(next.rules, first.rules);
      expect(next.style.displayCount(12), isNull);
      expect(next.style.displayCount(13), 13);
      expect(next.style.fontScaleFor(49), 1);
      expect(first.style.fontScaleFor(49), 2);
      await prefs.write(K.mergeDanmakuWindowSeconds.to(40));
      expect(read().rules.windowMs, 40000);
      expect(read().rules, isNot(first.rules));
      await prefs.resetAll(DanmakuMergePreferences.keys);
      expect(read(), first);
    },
  );

  test(
    'invalid legacy values are read safely without mutating the box',
    () async {
      for (final key in DanmakuMergePreferences.keys.whereType<IntKey>()) {
        if (key.max == null) continue;
        final high = key.max!.toInt() + 1;
        await localBoxes.setting.put(key.address, high);
        expect(prefs.read(key), key.initial);
        expect(localBoxes.setting.get(key.address), high);
        expect(() => key.to(high), throwsArgumentError);
        expect(() => key.to(key.min!.toInt() - 1), throwsArgumentError);
      }
      await localBoxes.setting.put('danmakuEnlargeLogBase', 1);
      expect(DanmakuMergePreferences.read(prefs).style.fontScaleFor(49), 2);
    },
  );

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(520, 720),
    double scale = 1,
    bool reduce = false,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
            disableAnimations: reduce,
          ),
          child: const DanmakuMergeSettingPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a drag has one local label, cancels cleanly and saves only on release',
    (tester) async {
      await open(tester);
      final target = find.byType(Slider).first;
      Slider current() => tester.widget<Slider>(target);
      int stored() => prefs.read(K.mergeDanmakuWindowSeconds);
      expect(current().value, 20);
      for (final cancel in [true, false]) {
        final gesture = await tester.startGesture(tester.getCenter(target));
        await gesture.moveBy(const Offset(90, 0));
        await tester.pump(const Duration(milliseconds: 64));
        final value = current().value.round();
        expect(value, greaterThan(20));
        expect(current().label, '${value}s');
        expect(find.text(current().label!), findsOneWidget);
        expect(stored(), 20);
        if (cancel) {
          await gesture.cancel();
        } else {
          await gesture.up();
        }
        await tester.pumpAndSettle();
        expect(stored(), cancel ? 20 : value);
        expect(current().value, stored());
      }
      await prefs.writeAll([
        K.mergeDanmaku.to(false),
        K.mergeDanmakuWindowSeconds.to(12),
        K.blockToast.to(false),
      ]);
      await tester.pumpAndSettle();
      expect(current().value, 12);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).value,
        isFalse,
      );
      await tester.tap(find.text('重置'));
      await tester.pumpAndSettle();
      expect(current().value, 20);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile).first).value,
        isTrue,
      );
      expect(prefs.read(K.blockToast), isFalse);
      expect(DanmakuMergePreferences.keys.any(prefs.modified), isFalse);
    },
  );

  testWidgets(
    'narrow reduced motion still exposes legacy presets, labels and enlarged options',
    (tester) async {
      await prefs.write(K.mergeDanmakuMaxDistance.to(6));
      await open(tester, size: const Size(304, 770), scale: 2, reduce: true);
      Future<void> reveal(ReadKey<Object> key) async {
        final finder = find.byKey(ValueKey(key.address));
        await tester.scrollUntilVisible(
          finder,
          275,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await reveal(K.mergeDanmakuMarkPosition);
      expect(find.byType(SegmentedButton<int>), findsOneWidget);
      await reveal(K.danmakuEnlarge);
      await tester.ensureVisible(find.text('字号随数量放大'));
      await tester.tap(find.text('字号随数量放大'));
      await tester.pump();
      expect(prefs.read(K.danmakuEnlarge), isFalse);
      expect(
        find.byKey(ValueKey(K.danmakuEnlargeThreshold.address)),
        findsNothing,
      );
      await reveal(K.mergeDanmakuMaxDistance);
      expect(find.text('6'), findsOneWidget);
      await reveal(K.mergeDanmakuRepresentativePercent);
      final slider = tester.widget<Slider>(
        find.descendant(
          of: find.byKey(ValueKey(K.mergeDanmakuRepresentativePercent.address)),
          matching: find.byType(Slider),
        ),
      );
      expect(slider.divisions, 20);
      expect(slider.semanticFormatterCallback!(55), '55%');
      expect(prefs.read(K.mergeDanmakuMaxDistance), 6);
    },
  );
}
