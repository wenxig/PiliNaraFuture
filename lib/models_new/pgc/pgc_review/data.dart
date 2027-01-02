import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/list.dart';

class PgcReviewData {
  List<PgcReviewItemModel>? list;
  String? next;
  int? count;

  PgcReviewData.fromJson(Map<String, dynamic> json)
    : list = json.objects('list', PgcReviewItemModel.fromJson),
      next = json['next'] as String?,
      count = (json['count'] ?? json['total']) as int?;
}
