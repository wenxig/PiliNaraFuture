import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_condition/data.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_result/data.dart';
import 'package:pilinarafuture/pages/pgc_index/controller.dart';

final class _Page extends PgcIndexController {
  _Page() : super(2);
  final conditions = Completer<LoadingState<PgcIndexConditionData>>();
  final queries = <Map<String, String?>>[];
  final reads = <Completer<LoadingState<PgcIndexResult>>>[];

  @override
  Future<LoadingState<PgcIndexConditionData>> loadOptions() =>
      conditions.future;

  @override
  Future<LoadingState<PgcIndexResult>> loadMatches(
    Map<String, String?> params,
  ) {
    queries.add(params);
    final result = Completer<LoadingState<PgcIndexResult>>();
    reads.add(result);
    return result.future;
  }
}

void main() {
  LoadingState<PgcIndexResult> data(int id) => Success(
    PgcIndexResult.fromJson({
      'list': [
        {'season_id': id},
      ],
    }),
  );
  final options = Success(
    PgcIndexConditionData.fromJson({
      'order': [
        {'name': 'Latest', 'field': 'time'},
        {'name': 'Popular', 'field': 'popular'},
      ],
      'filter': [
        {
          'field': 'area',
          'values': [
            {'keyword': 'all'},
          ],
        },
        {'values': <Object?>[]},
      ],
    }),
  );
  testWidgets(
    'a rapidly changing filter captures immutable requests and ignores the earlier result',
    (tester) async {
      final page = _Page()..start();
      addTearDown(page.dispose);
      page.conditions.complete(options);
      await tester.pump();
      final row = page.conditionState.value.data.first;
      final first = page.queryData();
      page
        ..select(row, row.choices.last)
        ..select(row, row.choices.last);
      expect(page.queries, [
        {'order': 'time', 'area': 'all'},
        {'order': 'popular', 'area': 'all'},
      ]);
      page.reads.last.complete(data(20));
      await page.queryData();
      page.reads.first.complete(data(10));
      await first;
      expect(page.loadingState.value.data!.single.seasonId, 20);
    },
  );
  testWidgets(
    'a late filter response cannot start a second request after leaving',
    (tester) async {
      final page = _Page()
        ..start()
        ..dispose();
      page.conditions.complete(options);
      await tester.pump();
      expect(page.queries, isEmpty);
    },
  );
}
