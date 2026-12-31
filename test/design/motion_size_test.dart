import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/design/motion/size.dart';

void main() {
  testWidgets(
    'intrinsic resize is interruptible and preserves the child on a live flag change',
    (tester) async {
      Future<void> size(double height, {bool reduced = false}) =>
          tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: Center(
                  child: MotionSize(
                    child: SizedBox(
                      width: 80,
                      height: height,
                      child: const _Editor(),
                    ),
                  ),
                ),
              ),
            ),
          );
      final box = find.byType(MotionSize);
      await size(20);
      final original = tester.state(find.byType(_Editor));
      await size(200);
      await tester.pump(const Duration(milliseconds: 70));
      final midpoint = tester.getSize(box).height;
      expect(midpoint, inExclusiveRange(20.0, 200.0));
      await size(30);
      expect(tester.getSize(box).height, closeTo(midpoint, 0.01));
      await size(80, reduced: true);
      expect(find.byType(AnimatedSize), findsNothing);
      expect(tester.getSize(box).height, 80);
      await size(155, reduced: true);
      expect(tester.getSize(box).height, 155);
      await size(70);
      expect(tester.state(find.byType(_Editor)), same(original));
      expect(tester.takeException(), isNull);
    },
  );
}

class _Editor extends StatefulWidget {
  const _Editor();
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
