import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_condition/value.dart';

class PgcCondition {
  String? field;
  String? name;

  PgcCondition({
    this.field,
    this.name,
  });
}

class PgcConditionFilter extends PgcCondition {
  List<PgcConditionValue>? values;

  PgcConditionFilter({super.field, super.name, this.values});

  factory PgcConditionFilter.fromJson(Map<String, dynamic> json) =>
      PgcConditionFilter(
        field: json['field'] as String?,
        name: json['name'] as String?,
        values: json.objects('values', PgcConditionValue.fromJson),
      );
}

class PgcConditionOrder extends PgcCondition {
  String? sort;

  PgcConditionOrder({super.field, super.name, this.sort});

  factory PgcConditionOrder.fromJson(Map<String, dynamic> json) =>
      PgcConditionOrder(
        field: json['field'] as String?,
        name: json['name'] as String?,
        sort: json['sort'] as String?,
      );
}
