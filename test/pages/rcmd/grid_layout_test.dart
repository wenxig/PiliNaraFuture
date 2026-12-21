import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/pages/rcmd/grid_layout.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final (width, columns) in [(180.0, 1), (360.0, 2), (960.0, 6)]) {
    testWidgets('recommendation gutters align at width $width', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const gridKey = ValueKey('grid');

      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: width,
              height: 730,
              child: Container(
                key: gridKey,
                margin: RcmdGridLayout.margin,
                child: CustomScrollView(
                  slivers: [
                    SliverGrid.builder(
                      gridDelegate: RcmdGridLayout.delegate(
                        cardWidth: 180,
                        textScaler: TextScaler.noScaling,
                      ),
                      itemCount: columns * 2,
                      itemBuilder: (_, index) => SizedBox(key: ValueKey(index)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final grid = tester.getRect(find.byKey(gridKey));
      Rect card(int index) => tester.getRect(find.byKey(ValueKey(index)));
      expect(card(0).left - grid.left, closeTo(4, 0.001));
      expect(grid.right - card(columns - 1).right, closeTo(4, 0.001));
      for (var index = 1; index < columns; index++) {
        expect(card(index).top, closeTo(card(0).top, 0.001));
        expect(card(index).left - card(index - 1).right, closeTo(4, 0.001));
      }
      expect(card(columns).top - card(0).bottom, closeTo(8, 0.001));
    });
  }
}
