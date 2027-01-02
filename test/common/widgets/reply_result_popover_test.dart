import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/presentation/reply_result_popover.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets('检测浮层从按钮展开，可中途反向，减少动态效果 $reduced', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: const Align(
                alignment: Alignment.bottomRight,
                child: ReplyResultPopover(
                  trigger: Text('72%'),
                  details: SizedBox(height: 120, child: Text('details')),
                ),
              ),
            ),
          ),
        ),
      );
      final trigger = find.text('72%');
      final details = find.text('details');
      ScaleTransition scale() => tester.widget<ScaleTransition>(
        find
            .ancestor(of: details, matching: find.byType(ScaleTransition))
            .first,
      );
      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(scale().alignment.y, 1);
      expect(scale().alignment.x, greaterThan(0));
      expect(
        scale().scale.value,
        reduced ? equals(1) : inExclusiveRange(.952, 1),
      );
      await tester.tap(trigger);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 15));
      final current = scale().scale.value;
      await tester.tap(trigger);
      await tester.pump();
      expect(scale().scale.value, closeTo(current, .001));
      await tester.pumpAndSettle();
      expect(scale().scale.value, 1);
      await tester.tapAt(const Offset(20, 20));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      expect(details, findsOneWidget);
      await tester.pumpAndSettle();
      expect(details, findsNothing);
    });
  }
}
