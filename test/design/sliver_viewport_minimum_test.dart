import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/design/sliver_viewport_minimum.dart';

void main() {
  late ScrollController controller;
  setUp(() => controller = ScrollController());
  tearDown(() => controller.dispose());

  Widget content(Widget sliver, {double height = 200}) => Directionality(
    textDirection: TextDirection.ltr,
    child: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: 320,
        height: height,
        child: CustomScrollView(
          controller: controller,
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 75)),
            SliverViewportMinimum(sliver: sliver),
          ],
        ),
      ),
    ),
  );

  for (final asList in [true, false]) {
    testWidgets(
      'short ${asList ? 'list' : 'error'} can align its first row and only hits content',
      (tester) async {
        var taps = 0;
        final row = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox(height: 42, child: Text('first')),
        );
        await tester.pumpWidget(
          content(
            asList
                ? SliverList.builder(itemBuilder: (_, _) => row, itemCount: 1)
                : SliverToBoxAdapter(child: row),
          ),
        );
        expect(controller.position.maxScrollExtent, 75);
        controller.jumpTo(75);
        await tester.pump();
        expect(tester.getTopLeft(find.text('first')), Offset.zero);
        await tester.tapAt(const Offset(35, 18));
        await tester.tapAt(const Offset(35, 75));
        expect(taps, 1);
      },
    );
  }

  testWidgets('long lists stay lazy and keep their full extent when resized', (
    tester,
  ) async {
    final built = <int>{};
    final list = SliverList.builder(
      itemCount: 100,
      itemBuilder: (_, index) {
        built.add(index);
        return SizedBox(
          key: ValueKey(index),
          height: 50,
          child: Text('row $index'),
        );
      },
    );
    await tester.pumpWidget(content(list));
    expect(built.length, lessThan(20));
    expect(controller.position.maxScrollExtent, 4875);
    await tester.pumpWidget(content(list, height: 320));
    expect(controller.position.maxScrollExtent, 4755);
    controller.jumpTo(4755);
    await tester.pumpAndSettle();
    expect(find.text('row 99'), findsOneWidget);
    expect(tester.getBottomLeft(find.byKey(const ValueKey(99))).dy, 320);
  });

  testWidgets('minimum follows the current viewport after a size change', (
    tester,
  ) async {
    const box = SliverToBoxAdapter(child: SizedBox(height: 240));
    await tester.pumpWidget(content(box));
    expect(controller.position.maxScrollExtent, 115);
    await tester.pumpWidget(content(box, height: 300));
    expect(controller.position.maxScrollExtent, 75);
    await tester.pumpWidget(content(box, height: 120));
    expect(controller.position.maxScrollExtent, 195);
  });
}
