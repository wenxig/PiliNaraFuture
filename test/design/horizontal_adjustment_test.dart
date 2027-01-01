import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/horizontal_adjustment.dart';

void main() {
  testWidgets(
    'a reversed handle adjusts with arrows, touch and accessibility without committing cancellation',
    (tester) async {
      final current = ValueNotifier(15.0);
      final saves = <double>[];
      addTearDown(current.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ValueListenableBuilder(
                valueListenable: current,
                builder: (context, value, _) => HorizontalAdjustment(
                  label: 'resize',
                  value: value,
                  min: 1,
                  max: 40,
                  unitsPerPixel: -.25,
                  onChanged: (next) => current.value = next,
                  onCommit: saves.add,
                  child: const SizedBox(width: 48, height: 140),
                ),
              ),
            ),
          ),
        ),
      );
      final target = find.byType(HorizontalAdjustment);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(current.value, 14);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      final finder = find.semantics.byLabel('resize');
      tester.semantics.increase(finder);
      await tester.pump();
      expect(current.value, 16);
      tester.semantics.decrease(finder);
      await tester.pump();
      expect(saves, [14, 15, 16, 15]);
      final gesture = await tester.startGesture(tester.getCenter(target));
      await gesture.moveBy(const Offset(90, 0));
      await tester.pump();
      expect(current.value, 1);
      await gesture.cancel();
      await tester.pump();
      expect(current.value, 15);
      expect(saves, hasLength(4));
      await tester.drag(target, const Offset(-180, 0));
      await tester.pumpAndSettle();
      expect(saves, [14, 15, 16, 15, 40]);
    },
  );
}
