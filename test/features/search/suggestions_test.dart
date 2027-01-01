import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/search/presentation/suggestions.dart';
import 'package:pilinarafuture/models/search/suggest.dart';

void main() {
  test(
    'malformed tags cannot hide later terms, with a fallback for missing names',
    () {
      final results = SearchSuggestModel.fromJson({
        'tag': [
          null,
          {'name': 'invalid'},
          {'name': 'wrong', 'term': 0},
          {'term': ' '},
          {'term': 'a'},
          {'term': 'b', 'name': '<em>b</em>'},
        ],
      });
      expect(results.items, [
        (term: 'a', text: 'a'),
        (term: 'b', text: '<em>b</em>'),
      ]);
      expect(results.items.clear, throwsUnsupportedError);
    },
  );

  for (final reduced in [false, true]) {
    testWidgets(
      'suggestions remain lazy and closing rows lose actions immediately (reduced=$reduced)',
      (t) async {
        final picks = <String>[];
        final a = List.generate(
          1200,
          (i) => (term: 'term $i', text: 'hint $i'),
        );
        final b = [(term: 'next', text: 'next row')];
        Future<void> show(List<SearchSuggestion> rows) => t.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Scaffold(
                body: CustomScrollView(
                  slivers: [
                    SearchSuggestions(items: rows, onChoose: picks.add),
                    const SliverToBoxAdapter(child: Text('rest')),
                  ],
                ),
              ),
            ),
          ),
        );
        final first = find.text('hint 0', findRichText: true);
        await show(const []);
        await show(a);
        await t.pump(const Duration(milliseconds: 35));
        expect(first, findsOneWidget);
        expect(find.text('hint 1199', findRichText: true), findsNothing);
        final pos = t.getCenter(first);
        final old = t
            .widget<InkWell>(
              find.ancestor(of: first, matching: find.byType(InkWell)).first,
            )
            .onTap!;
        await show(const []);
        old();
        await t.tapAt(pos);
        await t.pump(const Duration(milliseconds: 16));
        expect(picks, isEmpty);
        expect(first, reduced ? findsNothing : findsOneWidget);
        await show(b);
        await t.pumpAndSettle();
        expect(first, findsNothing);
        await t.tap(find.text('next row', findRichText: true));
        expect(picks, ['next']);
        await show(const []);
        await t.pumpAndSettle();
        expect(find.text('next row', findRichText: true), findsNothing);
        expect(t.getTopLeft(find.text('rest')).dy, 0);
        expect(t.takeException(), isNull);
      },
    );
  }
}
