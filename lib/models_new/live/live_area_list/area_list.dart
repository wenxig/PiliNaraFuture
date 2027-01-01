import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_item.dart';

class AreaList {
  String? name;
  List<AreaItem>? areaList;

  AreaList.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String? ?? '',
      areaList = json.objects('area_list', AreaItem.fromJson);
}
