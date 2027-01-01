import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/design/motion/load_transition.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/presentation/results.dart';

void main() {
  testWidgets(
    'one sliver per phase, no duplicate tags, and no new motion for paging',
    (t) async {
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      final items = List<int>.generate(200, (i) => i);
      var created = 0;
      var retries = 0;
      Widget sample(
        LoadingState<List<int>?> state, {
        bool reduced = false,
        bool visible = true,
      }) => MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: TickerMode(
              enabled: visible,
              child: CustomScrollView(
                controller: scroll,
                slivers: [
                  resultsSliver(
                    state,
                    onReload: () => retries++,
                    loading: () => const SliverToBoxAdapter(
                      child: Hero(tag: 'x', child: Text('skeleton')),
                    ),
                    empty: () =>
                        const SliverToBoxAdapter(child: Text('filtered')),
                    content: (rows) => SliverFixedExtentList.builder(
                      itemCount: rows.length,
                      itemExtent: 120,
                      itemBuilder: (_, i) {
                        created++;
                        return i == 0
                            ? const Hero(tag: 'x', child: Text('first'))
                            : Text('row ${rows[i]}');
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      double opacity() => t
          .widget<SliverFadeTransition>(find.byType(SliverFadeTransition))
          .opacity
          .value;
      await t.pumpWidget(sample(LoadingState.loading()));
      expect(opacity(), 1);
      expect(created, 0);
      final success = Success(items);
      await t.pumpWidget(sample(success));
      expect(opacity(), inExclusiveRange(0, 1));
      expect(find.text('skeleton'), findsNothing);
      expect(find.text('first'), findsOneWidget);
      expect(created, lessThan(15));
      await t.pump(const Duration(milliseconds: 40));
      final mid = opacity();
      items.add(200);
      await t.pumpWidget(sample(success));
      expect(opacity(), mid);
      await t.pumpAndSettle();
      scroll.jumpTo(1200);
      await t.pumpAndSettle();
      items.add(201);
      await t.pumpWidget(sample(success));
      expect(opacity(), 1);
      expect(scroll.offset, 1200);
      items.clear();
      await t.pumpWidget(sample(success));
      expect(opacity(), lessThan(1));
      await t.pumpAndSettle();
      expect(find.text('filtered'), findsOneWidget);
      await t.pumpWidget(sample(const Failure('offline')));
      expect(opacity(), lessThan(1));
      expect(t.widget<HttpError>(find.byType(HttpError)).errMsg, 'offline');
      await t.pumpWidget(sample(const Failure('offline'), reduced: true));
      expect(opacity(), 1);
      await t.tap(find.byType(FilledButton));
      expect(retries, 1);
      await t.pumpAndSettle();
      await t.pumpWidget(sample(LoadingState.loading(), visible: false));
      expect(opacity(), 1);
      await t.pumpWidget(sample(const Success([1]), visible: false));
      await t.pumpWidget(sample(const Success([1])));
      expect(opacity(), 1);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('a retry resolving on the next frame carries the fade through', (
    t,
  ) async {
    Widget box(LoadingState<int> state) => MaterialApp(
      home: LoadTransition(state: state, child: const SizedBox()),
    );
    double opacity() => t
        .widget<FadeTransition>(
          find.descendant(
            of: find.byType(LoadTransition),
            matching: find.byType(FadeTransition),
          ),
        )
        .opacity
        .value;
    await t.pumpWidget(box(const Failure('retry')));
    await t.pumpWidget(box(LoadingState.loading()));
    await t.pump(const Duration(milliseconds: 16));
    final started = opacity();
    await t.pumpWidget(box(const Success(7)));
    expect(opacity(), started);
    await t.pumpAndSettle();
    expect(opacity(), 1);
  });
}
