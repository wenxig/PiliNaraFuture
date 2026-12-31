import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/order_draft.dart';
import 'package:pilinarafuture/features/favorites/domain/resource_order.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/media.dart';
import 'package:pilinarafuture/presentation/order_page.dart';

void main() {
  test('the accepted wire format distinguishes media type and preserves repeated moves', () {
    final draft =
        OrderDraft<FavDetailItemModel>([
            FavDetailItemModel(id: 41, type: 2),
            FavDetailItemModel(id: 41, type: 12),
            FavDetailItemModel(id: 38, type: 2),
          ], resourceKey)
          ..move(2, 0)
          ..move(0, 1)
          ..move(2, 1);
    expect(resourceOrder(draft), '0:0:38:2,41:2:38:2,41:2:41:12');
  });
  test(
    'anchors use the final preceding row both ways, including at the front',
    () {
      final original = ['a', 'b', 'c'];
      final draft = OrderDraft<String>(original, (e) => e)
        ..move(0, 2)
        ..move(2, 1)
        ..move(1, 0)
        ..move(2, 2);
      expect(draft.moves, [
        (item: 'a', after: 'c'),
        (item: 'a', after: 'b'),
        (item: 'a', after: null),
      ]);
      expect(original, ['a', 'b', 'c']);
      expect(draft.snapshot(), original);
    },
  );
  test('an overlapping page does not undo a drag, and identical ids of different types survive', () {
    final data = [(1, 1), (2, 2), (1, 3)];
    final draft = OrderDraft(data, (e) => e)
      ..move(0, 2)
      ..append([...data, (4, 4)]);
    expect(draft.snapshot(), [(2, 2), (1, 3), (1, 1), (4, 4)]);
    expect(draft.keyAt(2), (1, 1));
    final copy = draft.snapshot()..clear();
    expect(copy, isEmpty);
    expect(draft.length, 4);
  });

  for (final reduced in [true, false]) {
    testWidgets(
      'locked first row, failed save and cancellation preserve the source (reduced=$reduced)',
      (tester) async {
        final original = [10, 20, 30];
        final response = Completer<LoadingState<void>>();
        int blocked = 0;
        int commits = 0;
        List<int>? result;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Material(
                child: TextButton(
                  onPressed: () async {
                    result = await editOrder<int>(
                      context,
                      title: 'order',
                      items: original,
                      identity: (e) => e,
                      row: (_, n, _) => ListTile(title: Text('$n')),
                      lockedFirst: () => blocked++,
                      save: (draft) {
                        commits++;
                        return response.future;
                      },
                    );
                  },
                  child: const Text('edit'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('edit'));
        await tester.pumpAndSettle();
        final list = tester.widget<ReorderableListView>(
          find.byType(ReorderableListView),
        );
        list.onReorderItem!(0, 1);
        list.onReorderItem!(2, 0);
        expect(blocked, 2);
        list.onReorderItem!(2, 1);
        await tester.pump();
        expect(
          tester.getTopLeft(find.text('30')).dy,
          lessThan(tester.getTopLeft(find.text('20')).dy),
        );
        final submit = tester
            .widget<TextButton>(find.byType(TextButton))
            .onPressed!;
        submit();
        submit();
        await tester.pump();
        expect(commits, 1);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(
          tester.widget<TextButton>(find.byType(TextButton)).onPressed,
          isNull,
        );
        response.complete(const Failure(null, kind: FailureKind.cancelled));
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextButton>(find.byType(TextButton)).onPressed,
          isNotNull,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(result, isNull);
        expect(original, [10, 20, 30]);
        expect(find.text('edit'), findsOneWidget);
      },
    );
  }
}
