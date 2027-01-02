import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/common/widgets/marquee.dart';

void main() {
  const target = ValueKey('track');
  Widget build({
    bool enabled = true,
    bool reduced = false,
    bool bounce = false,
    double extent = 200,
    Axis axis = Axis.horizontal,
  }) {
    final child = SizedBox(
      key: target,
      width: axis == Axis.horizontal ? extent : 30,
      height: axis == Axis.horizontal ? 30 : extent,
    );
    return MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: TickerMode(
            enabled: enabled,
            child: SizedBox(
              width: 100,
              height: 100,
              child: bounce
                  ? BounceMarquee(direction: axis, velocity: 100, child: child)
                  : NormalMarquee(direction: axis, velocity: 100, child: child),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'only overflowing visible titles advance, resume without a jump',
    (tester) async {
      double x() => tester.getTopLeft(find.byKey(target)).dx;
      await tester.pumpWidget(build(enabled: false));
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(build());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(x(), closeTo(-25, .01));
      await tester.pumpWidget(build(enabled: false));
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpWidget(build());
      await tester.pump();
      expect(x(), closeTo(-25, .01));
      await tester.pump(const Duration(milliseconds: 250));
      expect(x(), closeTo(-50, .01));
      await tester.pumpWidget(build(extent: 100));
      expect(x(), 0);
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(build());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1600));
      expect(x(), closeTo(-160, .01));
      await tester.pump(const Duration(milliseconds: 500));
      expect(x(), closeTo(-10, .01));
      await tester.pumpWidget(const SizedBox());
      expect(tester.binding.transientCallbackCount, 0);
    },
  );

  testWidgets('reduced motion keeps the entire label manually reachable', (
    tester,
  ) async {
    await tester.pumpWidget(build());
    await tester.pump();
    await tester.pumpWidget(build(reduced: true));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    expect(tester.getTopLeft(find.byKey(target)).dx, 0);
    expect(tester.binding.transientCallbackCount, 0);
    await tester.dragFrom(const Offset(85, 10), const Offset(-70, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(target)).dx, lessThan(0));
  });

  testWidgets('vertical bounce keeps its direction across rebuilds', (
    tester,
  ) async {
    double y() => tester.getTopLeft(find.byKey(target)).dy;
    await tester.pumpWidget(build(bounce: true, axis: Axis.vertical));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1250));
    expect(y(), closeTo(-75, .01));
    await tester.pumpWidget(build(bounce: true, axis: Axis.vertical));
    await tester.pump(const Duration(milliseconds: 250));
    expect(y(), closeTo(-50, .01));
  });
}
