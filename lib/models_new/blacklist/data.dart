import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/blacklist/list.dart';

class BlackListData {
  List<BlackListItem>? list;
  int? total;

  BlackListData.fromJson(Map<String, dynamic> json)
    : list = json.objects('list', BlackListItem.fromJson),
      total = json['total'] as int?;
}
