import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/edge_dismiss.dart';

void main() {
  const target = ValueKey('target');
  for (final reduced in [false, true]) {
    testWidgets(
      'only a committed drag from either edge can dismiss reduced=$reduced',
      (tester) async {
        var closes = 0;
        var builds = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: Center(
              child: MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: SizedBox(
                  width: 360,
                  height: 550,
                  child: EdgeDismiss(
                    width: 360,
                    onDismiss: () {
                      closes++;
                      return false;
                    },
                    child: Builder(
                      builder: (_) {
                        builds++;
                        return const ColoredBox(
                          key: target,
                          color: Colors.amber,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final panel = find.byKey(target);
        final center = tester.getCenter(panel);
        await tester.drag(panel, const Offset(135, 0));
        await tester.pumpAndSettle();
        expect(closes, 0);
        for (final sign in [-1, 1]) {
          final start = center - Offset(172.0 * sign, 0);
          final movement = Offset(142.0 * sign, 0);
          final gesture = await tester.startGesture(start);
          await gesture.moveBy(movement);
          await tester.pump();
          expect(
            (tester.getCenter(panel) - center).dx * sign,
            reduced ? equals(0) : greaterThan(30),
          );
          await gesture.cancel();
          await tester.pumpAndSettle();
          expect(closes, 0);
          expect(tester.getCenter(panel), center);
        }
        final interrupted = await tester.startGesture(
          center - const Offset(170, 0),
        );
        await interrupted.moveBy(const Offset(85, 0));
        await tester.pump();
        await interrupted.cancel();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 35));
        final before = tester.getCenter(panel).dx;
        final next = await tester.startGesture(center - const Offset(174, 0));
        await next.moveBy(const Offset(32, 0));
        await tester.pump();
        if (!reduced) expect(tester.getCenter(panel).dx, greaterThan(before));
        await next.moveBy(const Offset(-29, 0));
        await next.up();
        await tester.pumpAndSettle();
        expect(closes, 0);
        for (final sign in [-1, 1]) {
          await tester.dragFrom(
            center - Offset(172.0 * sign, 0),
            Offset(140.0 * sign, 0),
          );
          await tester.pumpAndSettle();
          expect(tester.getCenter(panel), center);
        }
        expect(closes, 2);
        expect(builds, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'edge fling uses velocity and a second pointer cancels the gesture',
    (tester) async {
      var closes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: EdgeDismiss(
            width: 800,
            onDismiss: () {
              closes++;
              return false;
            },
            child: const ColoredBox(color: Colors.blue),
          ),
        ),
      );
      const from = Offset(8, 200);
      final first = await tester.startGesture(from);
      await first.moveBy(const Offset(160, 0));
      final other = await tester.startGesture(from + const Offset(100, 30));
      await other.up();
      await first.up();
      await tester.pumpAndSettle();
      expect(closes, 0);
      await tester.flingFrom(from, const Offset(72, 0), 1200);
      await tester.pumpAndSettle();
      expect(closes, 1);
    },
  );
}
