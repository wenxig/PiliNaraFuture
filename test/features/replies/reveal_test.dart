import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

import 'package:pilinarafuture/features/replies/presentation/highlight.dart';
import 'package:pilinarafuture/features/replies/presentation/reveal.dart';

void main() {
  for (final shared in [false, true]) {
    testWidgets(
      'variable-height replies reveal both directions without moving a sibling, shared=$shared',
      (tester) async {
        final reveal = ReplyReveal();
        final scroll = ScrollController();
        final list = ListController();
        addTearDown(scroll.dispose);
        addTearDown(list.dispose);
        late StateSetter render;
        final rows = List.generate(90, (_) => Object());
        final completed = <int>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Row(
                children: [
                  Expanded(
                    child: StatefulBuilder(
                      builder: (context, redraw) {
                        render = redraw;
                        return CustomScrollView(
                          controller: scroll,
                          slivers: [
                            SuperSliverList.builder(
                              listController: list,
                              itemCount: rows.length,
                              itemBuilder: (_, index) => reveal.row(
                                rows[index],
                                SizedBox(
                                  height: index.isEven ? 130 : 79,
                                  child: Text('reply-$index'),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  if (shared)
                    Expanded(
                      child: ListView(
                        controller: scroll,
                        children: const [SizedBox(height: 5000)],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        void jump(int index) {
          render(
            () => reveal.request(
              target: rows[index],
              position: scroll.positions.first,
              active: () => true,
              indexed: (scroll: scroll, index: index, list: list),
              onEnd: () => completed.add(index),
            ),
          );
        }

        jump(40);
        jump(73);
        for (final i in [73, 4]) {
          if (i == 4) jump(i);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          final row = find.text('reply-$i');
          expect(row, findsOneWidget);
          expect(tester.getTopLeft(row).dy, inInclusiveRange(0, 200));
          expect(find.byType(ReplyHighlight), findsOneWidget);
          if (shared) expect(scroll.positions.last.pixels, 0);
          await tester.pump(const Duration(milliseconds: 800));
          await tester.pumpAndSettle();
        }
        expect(completed, [73, 4]);
      },
    );
  }
}
