import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/horizontal_adjustment.dart';
import 'package:pilinarafuture/features/live/presentation/floating_card.dart';
import 'package:pilinarafuture/features/player/domain/double_tap_seek_layout.dart';
import 'package:pilinarafuture/pages/setting/pages/double_tap_seek_zone_setting.dart';
import 'package:pilinarafuture/pages/setting/pages/fullscreen_sc.dart';
import 'package:pilinarafuture/settings/seek.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/super_chat.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  setUp(() => localBoxes.setting.clear());

  test('fractional positions are rounded once and independent durations retain the fallback', () async {
    await prefs.writeAll([
      K.fastForBackwardDuration.to(12),
      K.doubleTapForwardDuration.to(0),
    ]);
    expect(prefs.doubleTapForwardDuration, 0);
    expect(prefs.doubleTapBackwardDuration, 12);
    final original = prefs.doubleTapLayout.draft;
    var current = original;
    for (var i = 0; i < 30; i++) {
      current = current.adjust(left: true, value: current.backward + .2);
    }
    expect(current.backward, closeTo(31, 1e-10));
    current = current.adjust(left: false, value: 65);
    expect(current.forward, 40);
    expect(current.adjust(left: true, value: double.nan), current);
    expect(current.adjust(left: true, value: -40).backward, 1);
    expect(current.adjust(left: true, value: 65).center, 20);
    expect(prefs.doubleTapLayout.draft, original);
    await prefs.saveSeekLayout(current.layout);
    expect(prefs.doubleTapLayout.draft, (backward: 31.0, forward: 40.0));
  });

  test('non-finite and out-of-range stored previews fall back without damaging other settings', () async {
    final initial = SuperChatPreferences.read(prefs);
    await localBoxes.setting.putAll({
      K.fullScreenSCWidth.address: double.nan,
      K.fullScreenSCScale.address: -1,
      K.fullScreenSCOpacity.address: 2,
    });
    expect(SuperChatPreferences.read(prefs), initial);
    await prefs.writeAll([
      K.fullScreenSCScale.to(.888),
      K.fullScreenSCOpacity.to(.755),
    ]);
    final style = SuperChatPreferences.read(prefs);
    expect(style.scale, .89);
    expect(style.opacity, .76);
  });

  Future<void> size(WidgetTester tester, Size value) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(value);
  }

  testWidgets(
    'a small preview can drag, cancel, rotate, restore and save a pair',
    (tester) async {
      await size(tester, const Size(360, 780));
      final nav = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: nav,
          navigatorObservers: [FlutterSmartDialog.observer],
          builder: FlutterSmartDialog.init(),
          home: const Scaffold(),
        ),
      );
      final result = nav.currentState!.push<bool>(
        MaterialPageRoute(builder: (_) => const DoubleTapSeekZoneSettingPage()),
      );
      await tester.pumpAndSettle();
      final backward = find.byKey(const ValueKey('seek-backward'));
      final forward = find.byKey(const ValueKey('seek-forward'));
      double read(Finder finder) =>
          tester.widget<HorizontalAdjustment>(finder).value;
      final gesture = await tester.startGesture(tester.getCenter(backward));
      await gesture.moveBy(const Offset(65, 0));
      await tester.pump();
      expect(read(backward), greaterThan(25));
      await gesture.cancel();
      await tester.pump();
      expect(read(backward), 25);
      await tester.drag(backward, const Offset(-180, 0));
      await tester.pumpAndSettle();
      expect(read(backward), 1);
      expect(tester.getTopLeft(backward).dx, greaterThanOrEqualTo(0));
      await tester.tap(find.text('横屏预览'));
      await tester.binding.setSurfaceSize(const Size(780, 360));
      await tester.pumpAndSettle();
      expect(read(backward), 1);
      await tester.drag(forward, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(read(forward), 40);
      expect(prefs.doubleTapLayout.forwardPercent, 25);
      await tester.tap(find.text('竖屏预览'));
      await tester.binding.setSurfaceSize(const Size(360, 780));
      await tester.pumpAndSettle();
      expect(read(forward), 40);
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(await result, isTrue);
      expect(prefs.doubleTapLayout.draft, (backward: 1.0, forward: 40.0));
      unawaited(SmartDialog.dismiss<void>(status: SmartStatus.allToast));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'compact large type preview leaves both handles in bounds and reset available',
    (tester) async {
      const viewport = Size(292, 580);
      await size(tester, viewport);
      await prefs.saveSeekLayout(
        const DoubleTapSeekLayout(backwardPercent: 1, forwardPercent: 1),
      );
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: viewport,
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: DoubleTapSeekZoneSettingPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HorizontalAdjustment), findsNWidgets(2));
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('重置'));
      await tester.pump();
      expect(
        tester
            .widgetList<HorizontalAdjustment>(find.byType(HorizontalAdjustment))
            .map((e) => e.value),
        [25, 25],
      );
      expect(prefs.doubleTapLayout.draft, (backward: 1.0, forward: 1.0));
    },
  );

  testWidgets(
    'scaled cards keep a full-size usable width handle and both sliders reflect reset',
    (tester) async {
      const viewport = Size(720, 366);
      await size(tester, viewport);
      await prefs.writeAll([
        K.fullScreenSCWidth.to(250),
        K.fullScreenSCScale.to(.4),
        K.fullScreenSCOpacity.to(.64),
      ]);
      await tester.pumpWidget(const MaterialApp(home: FullScreenSc()));
      await tester.pumpAndSettle();
      final handle = find.byKey(const ValueKey('super-chat-width'));
      final card = find.byType(FloatingChatCard);
      expect(tester.getSize(handle).width, 48);
      expect(tester.getSize(card).width, closeTo(100, .01));
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await gesture.moveBy(const Offset(48, 0));
      await tester.pump();
      expect(tester.getSize(card).width, greaterThan(100));
      expect(prefs.stored(K.fullScreenSCWidth), 250);
      await gesture.cancel();
      await tester.pump();
      expect(tester.getSize(card).width, closeTo(100, .01));
      await tester.drag(handle, const Offset(70, 0));
      await tester.pumpAndSettle();
      expect(prefs.stored(K.fullScreenSCWidth), greaterThan(250));
      expect(
        tester.widgetList<Slider>(find.byType(Slider)).map((s) => s.divisions),
        [90, 90],
      );
      await tester.tap(find.text('重置'));
      await tester.pumpAndSettle();
      expect(prefs.stored(K.fullScreenSCWidth), isNull);
      expect(
        tester.widgetList<Slider>(find.byType(Slider)).map((s) => s.value),
        [1, 1],
      );
      await prefs.writeAll([
        K.fullScreenSCWidth.to(25),
        K.fullScreenSCScale.to(.1),
      ]);
      await tester.pumpAndSettle();
      expect(tester.getSize(card).width, closeTo(2.5, .01));
      expect(tester.getSize(handle).height, greaterThanOrEqualTo(48));
      await tester.dragFrom(
        tester.getCenter(handle) + const Offset(18, 0),
        const Offset(32, 0),
      );
      await tester.pumpAndSettle();
      expect(prefs.stored(K.fullScreenSCWidth), greaterThan(25));
      expect(tester.getSize(handle).width, 48);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(handle, findsNothing);
    },
  );
}
