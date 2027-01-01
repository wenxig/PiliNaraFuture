import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/node_slider.dart';
import 'package:pilinarafuture/features/player/presentation/sleep_sheet.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/playback/sleep_timer.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  late PlaybackTimer timer;
  late Duration elapsed;
  setUp(() {
    elapsed = Duration.zero;
    timer = PlaybackTimer(elapsed: () => elapsed);
  });
  Future<void> open(
    WidgetTester tester, {
    bool audio = false,
    bool live = false,
    double scale = 1,
    bool reduced = false,
    Size size = const Size(390, 800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        builder: FlutterSmartDialog.init(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduced,
            ),
            child: child!,
          ),
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showPlaybackTimer(
                context,
                timer: timer,
                audio: audio,
                live: live,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    timer.close();
    unawaited(SmartDialog.dismiss<void>(status: SmartStatus.allToast));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('a hidden countdown sleeps and returns to the current second', (
    tester,
  ) async {
    timer.start(1);
    Future<void> mount(bool visible) => tester.pumpWidget(
      MaterialApp(
        home: TickerMode(
          enabled: visible,
          child: SleepCountdown(timer: timer),
        ),
      ),
    );
    await mount(true);
    expect(find.text('01:00'), findsOneWidget);
    elapsed = const Duration(milliseconds: 1410);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:59'), findsOneWidget);
    await mount(false);
    elapsed = const Duration(seconds: 31);
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('00:59'), findsOneWidget);
    await mount(true);
    expect(find.text('00:29'), findsOneWidget);
    timer.reset();
    await tester.pumpAndSettle();
    expect(find.text('00:29'), findsNothing);
    timer.close();
  });

  testWidgets(
    'narrow video panel wraps actions and retains options after selecting a preset',
    (tester) async {
      await open(tester, scale: 1.75, size: const Size(320, 680));
      final wait = find.text(tr('ui_metadata.shutdown_timer.wait_video'));
      await tester.ensureVisible(wait);
      await tester.pump();
      await tester.tap(wait);
      await tester.pumpAndSettle();
      expect(timer.waitForEnd.peek(), isTrue);
      final exit = find.text(tr('ui_metadata.shutdown_timer.exit_video'));
      await tester.ensureVisible(exit);
      await tester.pump();
      await tester.tap(exit);
      await tester.pumpAndSettle();
      expect(timer.action.peek(), SleepAction.exit);
      final preset = find.text(
        tr('ui_metadata.shutdown_timer.duration_minutes', [15]),
      );
      await tester.ensureVisible(preset);
      await tester.pump();
      await tester.tap(preset);
      await tester.pumpAndSettle();
      expect(timer.state.peek().minutes, 15);
      expect(find.byType(ChoiceChip), findsNothing);
      await close(tester);
    },
  );

  testWidgets(
    'the live timer neither offers nor clears the video waiting preference',
    (tester) async {
      timer.waitForEnd.value = true;
      await open(
        tester,
        live: true,
        reduced: true,
        size: const Size(640, 320),
        scale: 1.4,
      );
      expect(find.byType(SwitchListTile), findsNothing);
      expect(timer.waitForEnd.peek(), isTrue);
      await close(tester);
    },
  );

  testWidgets(
    'audio slider edits stay local until confirmation, custom wheels survive reverse transition',
    (tester) async {
      timer.start(67, audio: true);
      await open(tester, audio: true, scale: 1.4, size: const Size(340, 688));
      final slider = find.byType(NodeSlider);
      final current = tester.widget<NodeSlider>(slider);
      expect(
        current.label,
        tr('ui_metadata.shutdown_timer.duration_hours_minutes', [1, 7]),
      );
      current.onChanged!(2);
      await tester.pumpAndSettle();
      expect(timer.state.peek().minutes, 67);
      final custom = find.text(tr('ui_metadata.shutdown_timer.custom_time'));
      await tester.tap(custom);
      await tester.pumpAndSettle();
      await tester.tap(find.text(tr('ui_metadata.shutdown_timer.cancel')));
      await tester.pump(const Duration(milliseconds: 35));
      await tester.pumpAndSettle();
      expect(timer.state.peek().minutes, 67);
      await tester.tap(custom);
      await tester.pumpAndSettle();
      await tester.tap(find.text(tr('ui_metadata.shutdown_timer.confirm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 25));
      await tester.pumpAndSettle();
      expect(timer.state.peek().minutes, 10);
      expect(find.text('10:00'), findsOneWidget);
      expect(find.byType(NodeSlider), findsOneWidget);
      await close(tester);
    },
  );
}
