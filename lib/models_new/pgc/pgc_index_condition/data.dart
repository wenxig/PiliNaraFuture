import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_condition/sort.dart';

class PgcIndexConditionData {
  List<PgcConditionFilter>? filter;
  List<PgcConditionOrder>? order;

  PgcIndexConditionData.fromJson(Map<String, dynamic> json)
    : filter = json.objects('filter', PgcConditionFilter.fromJson),
      order = json.objects('order', PgcConditionOrder.fromJson);
}
