import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/pages/live_room/widgets/wide_layout.dart';

void main() {
  test('窄分屏上下布局，宽屏按视频比例分配空间并限制手动宽度', () {
    expect(LiveWideLayout.fits(const Size(640, 480)), isFalse);
    expect(LiveWideLayout.fits(const Size(800, 900)), isFalse);
    expect(LiveWideLayout.fits(const Size(660, 480)), isTrue);
    expect(LiveWideLayout.chatWidth(const Size(1280, 664), 16 / 9, null), 288);
    expect(LiveWideLayout.chatWidth(const Size(2560, 1024), 16 / 9, null), 640);
    expect(LiveWideLayout.chatWidth(const Size(1920, 1024), 9 / 16, null), 640);
    expect(LiveWideLayout.chatWidth(const Size(1920, 1024), 16 / 9, null), 340);
    for (final width in [660.0, 720.0, 1024.0, 1280.0, 1920.0, 3440.0]) {
      for (final manual in [null, 100.0, 300.0, 980.0]) {
        final chat = LiveWideLayout.chatWidth(Size(width, 480), 4 / 3, manual);
        expect(chat, inInclusiveRange(260, 720));
        expect(width - chat, greaterThanOrEqualTo(400));
      }
    }
  });

  for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
    testWidgets('$kind 拖动、收起、切换榜单和全屏时保留聊天状态与手动宽度', (tester) async {
      final width = ValueNotifier<double?>(null);
      addTearDown(width.dispose);
      const video = ValueKey('video');
      const chat = ValueKey('chat');
      const panel = ValueKey('panel');
      final divider = find.byKey(const ValueKey('live-divider'));
      Future<void> layout({
        bool collapsed = false,
        bool fullscreen = false,
        bool board = false,
        double w = 1280,
      }) async {
        await tester.binding.setSurfaceSize(Size(w, 664));
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: LiveWideLayout(
                widthOverride: width,
                aspectRatio: 16 / 9,
                collapsed: collapsed,
                fullscreen: fullscreen,
                player: (size) => SizedBox.fromSize(key: video, size: size),
                chat: const SizedBox.expand(key: chat),
                panel: board ? const SizedBox.expand(key: panel) : null,
              ),
            ),
          ),
        );
      }

      addTearDown(() => tester.binding.setSurfaceSize(null));
      double measured(Key key) => tester.getSize(find.byKey(key)).width;
      await layout();
      expect(measured(video), 992);
      final original = tester.element(find.byKey(chat));
      final cancelled = await tester.startGesture(
        tester.getCenter(divider),
        kind: kind,
      );
      await cancelled.moveBy(const Offset(-80, 0));
      await tester.pump();
      expect(width.value, isNotNull);
      await cancelled.cancel();
      await tester.pump();
      expect(width.value, isNull);
      expect(measured(chat), 288);
      final gesture = await tester.startGesture(
        tester.getCenter(divider),
        kind: kind,
      );
      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(-120, 0));
      await gesture.up();
      await tester.pump();
      final dragged = measured(chat);
      expect(dragged, greaterThan(380));
      expect(measured(video) + dragged, 1280);
      await layout(w: 720);
      expect(measured(chat), 320);
      await layout(collapsed: true);
      expect(measured(video), 1280);
      expect(find.byKey(chat), findsNothing);
      expect(divider, findsNothing);
      await layout(collapsed: true, board: true);
      expect(measured(panel), dragged);
      expect(
        tester.getTopRight(find.byKey(video)),
        tester.getTopLeft(find.byKey(panel)),
      );
      await layout(fullscreen: true);
      expect(measured(video), 1280);
      expect(find.byKey(chat), findsNothing);
      await layout(fullscreen: true, board: true);
      expect(measured(video), 1280);
      expect(tester.getTopRight(find.byKey(panel)).dx, 1280);
      await layout();
      expect(tester.element(find.byKey(chat)), same(original));
      expect(measured(chat), dragged);
      await tester.tap(divider);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(divider);
      await tester.pumpAndSettle();
      expect(width.value, isNull);
      expect(measured(chat), 288);
    });
  }
}
