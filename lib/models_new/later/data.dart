import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/later/list.dart';

class LaterData {
  int? count;
  List<LaterItemModel>? list;

  LaterData.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      list = json.objects('list', LaterItemModel.fromJson);
}
