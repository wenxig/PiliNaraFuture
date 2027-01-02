import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/pgc.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_condition/data.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_condition/sort.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_condition/value.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_result/data.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_result/list.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef IndexChoice = ({String name, String? value});

final class IndexFilter {
  IndexFilter(this.field, List<IndexChoice> values)
    : choices = List.unmodifiable(values),
      selected = signal(values.firstOrNull?.value);
  final String field;
  final List<IndexChoice> choices;
  final Signal<String?> selected;

  static List<IndexFilter> parse(PgcIndexConditionData data) {
    final order = data.order;
    return [
      if (order != null && order.isNotEmpty)
        IndexFilter('order', [
          for (final item in order) (name: item.name ?? '', value: item.field),
        ]),
      for (final filter in data.filter ?? const <PgcConditionFilter>[])
        if (filter.field case final String key when key.isNotEmpty)
          IndexFilter(key, [
            for (final item in filter.values ?? const <PgcConditionValue>[])
              (name: item.name ?? '', value: item.keyword),
          ]),
    ];
  }
}

class PgcIndexController extends ListPageModel<PgcIndexResult, PgcIndexItem> {
  PgcIndexController(this.indexType);
  final int? indexType;
  final conditionState = signal(LoadingState<List<IndexFilter>>.loading());
  final isExpand = signal(false);
  int _revision = 0;

  @override
  void initialize() {
    super.initialize();
    getPgcIndexCondition();
  }

  Future<LoadingState<PgcIndexConditionData>> loadOptions() =>
      PgcHttp.pgcIndexCondition(
        seasonType: indexType == null ? 1 : null,
        type: 0,
        indexType: indexType,
      );

  Future<void> getPgcIndexCondition() async {
    final revision = ++_revision;
    final result = await loadOptions();
    if (disposed || revision != _revision) return;
    conditionState.value = result.mapSuccess(IndexFilter.parse);
    if (result.isSuccess) replaceQuery();
  }

  void select(IndexFilter filter, IndexChoice choice) {
    if (disposed || filter.selected.peek() == choice.value) return;
    filter.selected.value = choice.value;
    replaceQuery();
  }

  @override
  Future<LoadingState<PgcIndexResult>> customGetData() => loadMatches({
    for (final filter in conditionState.peek().data)
      filter.field: filter.selected.peek(),
  });

  Future<LoadingState<PgcIndexResult>> loadMatches(
    Map<String, String?> params,
  ) => PgcHttp.pgcIndexResult(
    page: page,
    params: params,
    seasonType: indexType == null ? 1 : null,
    type: 0,
    indexType: indexType,
  );

  @override
  List<PgcIndexItem>? getDataList(PgcIndexResult response) {
    isEnd = (response.hasNext ?? 0) == 0;
    return response.list;
  }
}
