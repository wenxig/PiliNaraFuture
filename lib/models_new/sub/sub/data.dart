import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';

class SubData {
  int? count;
  List<SubItemModel>? list;
  bool? hasMore;

  SubData.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      list = json.objects('list', SubItemModel.fromJson),
      hasMore = json['has_more'] as bool?;
}
