import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/expandable.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/list_morph.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_morph.dart';

void main() {
  const ms = Duration(milliseconds: 16);
  Widget page(Widget child) => MaterialApp(home: Scaffold(body: child));

  for (final delay in [36, 82]) {
    testWidgets(
      'menu reverses and reopens from its live outline at ${delay}ms',
      (tester) async {
        final values = <int>[];
        await tester.pumpWidget(
          page(
            Align(
              alignment: Alignment.bottomRight,
              child: StaticPopupMenuButton<int>(
                onSelected: values.add,
                itemBuilder: (_) => [
                  for (var i = 0; i < 6; i++)
                    PopupMenuItem(value: i, child: Text('option $i')),
                ],
                child: const SizedBox(
                  width: 48,
                  height: 40,
                  child: Text('open'),
                ),
              ),
            ),
          ),
        );
        final button = find.text('open');
        final shape = find
            .ancestor(
              of: find.text('option 0'),
              matching: find.byType(PhysicalShape),
            )
            .last;
        Rect outline() => tester
            .widget<PhysicalShape>(shape)
            .clipper
            .getClip(tester.getSize(shape))
            .getBounds()
            .shift(tester.getTopLeft(shape));
        await tester.tap(button);
        await tester.pump();
        expect(
          outline(),
          tester.getRect(find.byType(StaticPopupMenuButton<int>)),
        );
        await tester.pump(Duration(milliseconds: delay));
        final opening = outline();
        expect(opening.height, inExclusiveRange(40, 300));
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pump();
        expect(outline().height, closeTo(opening.height, .001));
        await tester.pump(const Duration(milliseconds: 45));
        final closing = outline();
        expect(closing.height, lessThan(opening.height));
        await tester.tap(button);
        await tester.pump();
        expect(outline().height, closeTo(closing.height, .01));
        await tester.pumpAndSettle();
        expect(find.text('option 0'), findsOneWidget);
        expect(outline().right, lessThanOrEqualTo(792));
        expect(outline().bottom, lessThanOrEqualTo(592));
        await tester.tap(find.text('option 2'));
        await tester.pumpAndSettle();
        expect(values, [2]);
      },
    );
  }

  testWidgets('five taps preserve live height and release closing rows', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      page(
        MorphExpansionTile(
          title: const Text('toggle'),
          children: [
            SizedBox(
              height: 180,
              child: InkWell(onTap: () => taps++, child: const Text('row')),
            ),
          ],
        ),
      ),
    );
    double height() => tester.getSize(find.byType(MorphExpansionTile)).height;
    final start = height();
    for (var i = 0; i < 5; i++) {
      final before = height();
      await tester.tap(find.text('toggle'));
      await tester.pump();
      expect(height(), closeTo(before, .001));
      for (var j = 0; j < 5; j++) {
        final last = height();
        await tester.pump(ms);
        expect((height() - last).abs(), lessThan(40));
      }
      if (i.isOdd) await tester.tapAt(Offset(400, start + 5));
    }
    await tester.pumpAndSettle();
    expect(height(), start + 180);
    expect(taps, 0);
    await tester.tap(find.text('row'));
    expect(taps, 1);
  });

  testWidgets(
    'reduced motion shows the selected row of a long menu immediately',
    (tester) async {
      final dispatcher = tester.binding.platformDispatcher;
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      dispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await tester.pumpWidget(
        page(
          StaticPopupMenuButton<int>(
            initialValue: 38,
            itemBuilder: (_) => [
              for (var i = 0; i < 40; i++)
                PopupMenuItem(value: i, child: Text('row $i')),
            ],
            child: const Text('open'),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump();
      expect(find.text('row 38').hitTestable(), findsOneWidget);
      expect(
        ModalRoute.of(tester.element(find.text('row 38')))!.animation!.value,
        1,
      );
      await tester.tapAt(const Offset(700, 300));
      await tester.pumpAndSettle();
      expect(find.text('row 38'), findsNothing);
    },
  );

  testWidgets('dropdown keeps its hint, selection and keyboard focus', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(
      page(
        SizedBox(
          width: 180,
          child: StatefulBuilder(
            builder: (_, update) => MorphDropdown<int>(
              value: selected,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'field'),
              hint: const Text('choose'),
              items: const [
                DropdownMenuItem(value: 1, child: Text('one')),
                DropdownMenuItem(value: 2, child: Text('two')),
              ],
              onChanged: (value) => update(() => selected = value),
            ),
          ),
        ),
      ),
    );
    expect(find.text('choose'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('two').last);
    await tester.pumpAndSettle();
    expect(selected, 2);
    expect(find.text('two'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('one').hitTestable(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
  });

  for (final axis in Axis.values) {
    testWidgets('lazy $axis list pushes neighbours and reverses', (
      tester,
    ) async {
      Future<void> show(bool open) => tester.pumpWidget(
        page(
          CustomScrollView(
            scrollDirection: axis,
            slivers: [
              SliverMorph(
                open: open,
                sliver: SliverList.builder(
                  itemCount: 4,
                  itemBuilder: (_, _) => const SizedBox.square(dimension: 80),
                ),
              ),
              const SliverToBoxAdapter(child: Text('next')),
            ],
          ),
        ),
      );
      double position() {
        final p = tester.getTopLeft(find.text('next'));
        return axis == Axis.vertical ? p.dy : p.dx;
      }

      await show(false);
      await show(true);
      await tester.pump(const Duration(milliseconds: 60));
      final halfway = position();
      expect(halfway, inExclusiveRange(0, 320));
      await show(false);
      expect(position(), halfway);
      await tester.pumpAndSettle();
      expect(position(), 0);
    });
  }

  testWidgets(
    'panel swaps faces without resetting height and respects reduced motion',
    (tester) async {
      Future<void> show(bool open, {bool reduced = false}) => tester.pumpWidget(
        page(
          MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: ExpandablePanel(
              expand: open,
              collapsed: const SizedBox(height: 32, width: 120),
              expanded: const SizedBox(height: 200, width: 300),
            ),
          ),
        ),
      );
      double height() => tester.getSize(find.byType(ExpandablePanel)).height;
      await show(false);
      await show(true);
      await tester.pump(const Duration(milliseconds: 60));
      final halfway = height();
      expect(halfway, inExclusiveRange(32, 200));
      await show(false);
      expect(height(), halfway);
      await show(true, reduced: true);
      expect(height(), 200);
      await show(false, reduced: true);
      expect(height(), 32);
    },
  );
}
