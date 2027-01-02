import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/presentation/indent.dart';
import 'package:pilinarafuture/i18n/strings.dart';

void main() {
  const body = Key('body');
  var taps = 0, jumps = 0;
  Widget host(int depth, {bool reduced = false, double width = 320}) =>
      MaterialApp(
        home: Material(
          child: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: ReplyThreadedIndentBox(
                  depth: depth,
                  colors: const [Colors.blue, Colors.green, Colors.orange],
                  onTapLine: () => taps++,
                  onScrollLeft: () => jumps++,
                  child: const SizedBox(
                    key: body,
                    width: double.infinity,
                    height: 90,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets(
    'a deep tree reserves body space and keeps semantic depth and line input',
    (tester) async {
      await tester.pumpWidget(host(1));
      expect(tester.getTopLeft(find.byKey(body)).dx, 16);
      await tester.pumpWidget(host(10000));
      expect(tester.getSize(find.byKey(body)).width, 240);
      expect(
        find.bySemanticsLabel(tr('reply.tree.level', [10001])),
        findsOneWidget,
      );
      await tester.tapAt(const Offset(78, 30));
      await tester.pumpAndSettle();
      expect(taps, 1);
      await tester.pumpWidget(host(10000, width: 220));
      expect(tester.getSize(find.byKey(body)).width, 212);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'swipe is interactive, interruption settles without jumping and reduced motion snaps back',
    (tester) async {
      await tester.pumpWidget(host(7));
      final row = find.byKey(body);
      final start = tester.getTopLeft(row).dx;
      Future<TestGesture> slide(double travel) async {
        final gesture = await tester.startGesture(const Offset(250, 42));
        await gesture.moveBy(const Offset(-24, 0));
        await gesture.moveBy(Offset(-travel, 0));
        await tester.pump();
        return gesture;
      }

      final interrupted = await slide(80);
      expect(tester.getTopLeft(row).dx, lessThan(start));
      await interrupted.cancel();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row).dx, start);
      expect(jumps, 0);
      final full = await slide(90);
      expect(tester.getTopLeft(row).dx, closeTo(start - 60, .01));
      await full.up();
      await tester.pump();
      expect(jumps, 1);
      await tester.pump(const Duration(milliseconds: 24));
      expect(tester.getTopLeft(row).dx, inExclusiveRange(start - 60, start));
      await tester.pumpWidget(host(7, reduced: true));
      expect(tester.getTopLeft(row).dx, start);
      final direct = await slide(80);
      await direct.up();
      await tester.pump();
      expect(jumps, 2);
      expect(tester.getTopLeft(row).dx, start);

      final multi = await slide(80);
      final second = await tester.startGesture(
        const Offset(206, 46),
        pointer: 44,
      );
      await multi.up();
      await second.up();
      await tester.pump();
      expect(jumps, 2);
      expect(tester.getTopLeft(row).dx, start);
      final pad = await tester.createGesture(kind: PointerDeviceKind.trackpad);
      const position = Offset(240, 36);
      await pad.panZoomStart(position);
      await pad.panZoomUpdate(position, pan: const Offset(-30, 0));
      await pad.panZoomUpdate(position, pan: const Offset(-90, 0));
      await pad.panZoomEnd();
      await tester.pump();
      expect(jumps, 3);
      expect(tester.getTopLeft(row).dx, start);
    },
  );
}
