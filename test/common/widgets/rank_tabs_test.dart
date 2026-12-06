import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/models/common/rank_type.dart';
import 'package:pilinarafuture/pages/rank/rank_tabs.dart';

void main() {
  testWidgets(
    'ranking tabs scroll vertically and distinguish switching from reselecting',
    (tester) async {
      final controller = TabController(
        length: RankType.values.length,
        vsync: tester,
      );
      final taps = <(int, bool)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: Center(
              child: SizedBox(
                height: 220,
                child: RankTabs(
                  controller: controller,
                  onTap: (index) =>
                      taps.add((index, controller.indexIsChanging)),
                  centerOffset: () => 0,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('番剧'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('番剧'));
      await tester.pumpAndSettle();
      expect(taps, [(1, true), (1, false)]);
      controller.animateTo(RankType.variety.index);
      await tester.pumpAndSettle();
      expect(find.text('综艺').hitTestable(), findsOneWidget);
      await tester.dragUntilVisible(
        find.text('全站'),
        find.byType(SingleChildScrollView),
        const Offset(0, 150),
      );
      await tester.pumpAndSettle();
      expect(find.text('全站').hitTestable(), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );
}
