import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/pgc.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_condition/data.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_condition/sort.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_result/data.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_result/list.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class PgcIndexController
    extends CommonListController<PgcIndexResult, PgcIndexItem> {
  PgcIndexController(this.indexType);
  int? indexType;
  Signal<LoadingState<PgcIndexConditionData>> conditionState = signal(
    LoadingState<PgcIndexConditionData>.loading(),
  );

  late final Signal<bool> isExpand = signal(false);

  MapSignal<String, dynamic> indexParams = MapSignal(<String, dynamic>{});

  @override
  void onInit() {
    super.onInit();
    getPgcIndexCondition();
  }

  Future<void> getPgcIndexCondition() async {
    final res = await PgcHttp.pgcIndexCondition(
      seasonType: indexType == null ? 1 : null,
      type: 0,
      indexType: indexType,
    );
    if (res case Success(:final response)) {
      if (response.order?.isNotEmpty == true) {
        indexParams['order'] = response.order!.first.field;
      }
      if (response.filter?.isNotEmpty == true) {
        for (PgcConditionFilter item in response.filter!) {
          indexParams['${item.field}'] = item.values?.firstOrNull?.keyword;
        }
      }
      queryData();
    }
    conditionState.value = res;
  }

  @override
  Future<LoadingState<PgcIndexResult>> customGetData() =>
      PgcHttp.pgcIndexResult(
        page: page,
        params: indexParams,
        seasonType: indexType == null ? 1 : null,
        type: 0,
        indexType: indexType,
      );

  @override
  List<PgcIndexItem>? getDataList(PgcIndexResult response) {
    if (response.hasNext == null || response.hasNext == 0) {
      isEnd = true;
    }
    return response.list;
  }
}
