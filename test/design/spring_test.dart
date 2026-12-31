import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/design/motion/spring.dart';

void main() {
  testWidgets(
    'interrupting a spring retains its position and reduced motion snaps to the target',
    (tester) async {
      late Animation<double> animation;
      var built = 0;
      Widget page(bool open, {bool reduced = false}) => MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: SpringProgress(
          open: open,
          builder: (context, value) {
            animation = value;
            built++;
            return const SizedBox();
          },
        ),
      );
      await tester.pumpWidget(page(false));
      expect(animation.value, 0);
      await tester.pumpWidget(page(true));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final before = animation.value;
      expect(before, inExclusiveRange(0, 1));
      expect(built, 2);
      await tester.pumpWidget(page(false));
      expect(animation.value, closeTo(before, 0.001));
      await tester.pumpAndSettle();
      expect(animation.value, 0);
      expect(built, 3);
      await tester.pumpWidget(page(true));
      await tester.pumpWidget(page(true, reduced: true));
      expect(animation.value, 1);
      await tester.pumpWidget(page(false, reduced: true));
      expect(animation.value, 0);
      expect(tester.binding.transientCallbackCount, 0);
    },
  );
}
