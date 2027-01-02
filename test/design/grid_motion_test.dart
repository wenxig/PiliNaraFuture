import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/grid.dart';

class _Item {
  const _Item(this.id);
  final int id;
}

void main() {
  late List<_Item?> rows;
  int builds = 0;
  int pages = 0;
  setUp(() {
    rows = List<_Item?>.generate(10, _Item.new);
    builds = pages = 0;
  });
  Finder tile(int? id) => find.byKey(ValueKey(id));
  Widget grid({
    bool reduced = false,
    bool visible = true,
    double width = 300,
    bool rtl = false,
  }) => MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: TickerMode(
          enabled: visible,
          child: Directionality(
            textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: CustomScrollView(
                  slivers: [
                    ReflowGrid<_Item?>(
                      items: rows,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisExtent: 86,
                          ),
                      onEnd: () => pages++,
                      itemBuilder: (_, item, tileWidth) {
                        expect(tileWidth, closeTo(width / 3, 0.0001));
                        builds++;
                        return ColoredBox(
                          key: ValueKey(item?.id),
                          color: Colors.blue,
                          child: Text('${item?.id}'),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets('a removal drives only moving slots and the leaving opacity', (
    t,
  ) async {
    await t.pumpWidget(grid());
    SlideTransition slide(int id) => t.widget<SlideTransition>(
      find.ancestor(of: tile(id), matching: find.byType(SlideTransition)).first,
    );
    FadeTransition fade(int id) => t.widget<FadeTransition>(
      find.ancestor(of: tile(id), matching: find.byType(FadeTransition)).first,
    );
    final retained = t.element(tile(2));
    expect(slide(4).position, isA<AlwaysStoppedAnimation<Offset>>());
    rows.removeAt(3);
    await t.pumpWidget(grid());
    expect(slide(2).position, isA<AlwaysStoppedAnimation<Offset>>());
    expect(slide(4).position, isNot(isA<AlwaysStoppedAnimation<Offset>>()));
    expect(fade(4).opacity, same(kAlwaysCompleteAnimation));
    await t.pump(const Duration(milliseconds: 65));
    expect(fade(3).opacity.value, inExclusiveRange(0, 1));
    expect(t.element(tile(2)), same(retained));
    await t.pumpAndSettle();
    expect(t.element(tile(2)), same(retained));
    expect(slide(4).position, isA<AlwaysStoppedAnimation<Offset>>());
  });
  testWidgets(
    'a removal shifts survivors without rebuilding cards on ticks and can be interrupted',
    (t) async {
      await t.pumpWidget(grid());
      await t.pumpAndSettle();
      expect(pages, 1);
      expect(t.getTopLeft(tile(3)), const Offset(0, 86));
      rows.removeAt(0);
      await t.pumpWidget(grid());
      expect(t.getTopLeft(tile(3)), const Offset(0, 86));
      expect(find.bySemanticsLabel('0'), findsNothing);
      final built = builds;
      await t.pump(const Duration(milliseconds: 35));
      final mid = t.getTopLeft(tile(3));
      expect(mid.dx, inExclusiveRange(0, 200));
      expect(mid.dy, inExclusiveRange(0, 86));
      expect(builds, built);
      expect(pages, 1);
      rows.removeAt(0);
      await t.pumpWidget(grid());
      expect(t.getTopLeft(tile(3)).dx, closeTo(mid.dx, .01));
      expect(t.getTopLeft(tile(3)).dy, closeTo(mid.dy, .01));
      await t.pumpAndSettle();
      expect(find.text('0'), findsNothing);
      expect(find.text('1'), findsNothing);
      expect(t.getTopLeft(tile(3)), const Offset(100, 0));
      expect(pages, 2);
    },
  );

  testWidgets('repeated identities keep their independent slots', (t) async {
    rows[2] = rows[0];
    await t.pumpWidget(grid());
    await t.pumpAndSettle();
    expect(tile(0), findsNWidgets(2));
    expect(t.getTopLeft(tile(0).at(0)), Offset.zero);
    expect(t.getTopLeft(tile(0).at(1)), const Offset(200, 0));
    rows.removeAt(0);
    await t.pumpWidget(grid());
    expect(t.getTopLeft(tile(0)), const Offset(100, 0));
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'insertion and undo share the trajectory across a nullable divider and RTL',
    (t) async {
      rows.insert(1, null);
      await t.pumpWidget(grid(rtl: true));
      await t.pumpAndSettle();
      final initial = t.getTopLeft(tile(1));
      expect(initial.dx, 0);
      rows.removeAt(1);
      await t.pumpWidget(grid(rtl: true));
      await t.pump(const Duration(milliseconds: 40));
      final mid = t.getTopLeft(tile(1));
      expect(mid.dx, inExclusiveRange(0, 100));
      rows.insert(1, null);
      await t.pumpWidget(grid(rtl: true));
      expect(t.getTopLeft(tile(1)).dx, closeTo(mid.dx, .01));
      await t.pumpAndSettle();
      expect(t.getTopLeft(tile(1)), initial);
      expect(tile(null), findsOneWidget);
      rows.insert(0, const _Item(99));
      await t.pumpWidget(grid(rtl: true));
      await t.pump(const Duration(milliseconds: 70));
      await t.pumpWidget(grid(rtl: true, width: 450));
      await t.pumpAndSettle();
      expect(t.getTopLeft(tile(1)), const Offset(300, 86));
      expect(tile(99), findsOneWidget);
    },
  );

  testWidgets(
    'appending, replacing or changing accessibility settings leaves no stale card',
    (t) async {
      await t.pumpWidget(grid());
      await t.pumpAndSettle();
      rows.add(const _Item(12));
      await t.pumpWidget(grid());
      expect(pages, 2);
      expect(t.getTopLeft(tile(12)), const Offset(100, 258));
      rows.removeAt(0);
      await t.pumpWidget(grid());
      await t.pump(const Duration(milliseconds: 50));
      await t.pumpWidget(grid(reduced: true));
      expect(tile(0), findsNothing);
      expect(t.getTopLeft(tile(1)), Offset.zero);
      rows.removeAt(0);
      await t.pumpWidget(grid(reduced: true));
      expect(tile(1), findsNothing);
      rows = List<_Item?>.generate(10, (i) => _Item(20 + i));
      await t.pumpWidget(grid());
      expect(tile(20), findsOneWidget);
      expect(tile(2), findsNothing);
      rows.removeAt(0);
      await t.pumpWidget(grid());
      await t.pumpWidget(grid(visible: false));
      await t.pumpWidget(grid());
      expect(t.getTopLeft(tile(21)), Offset.zero);
      expect(tile(20), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}
