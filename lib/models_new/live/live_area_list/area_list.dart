import 'package:pilinarafuture/models_new/live/live_area_list/area_item.dart';

class AreaList {
  String? name;
  List<AreaItem>? areaList;

  AreaList.fromJson(Map<String, dynamic> json)
    : name = json['name'] ?? '',
      areaList = (json['area_list'] as List<dynamic>?)
          ?.map((e) => AreaItem.fromJson(e as Map<String, dynamic>))
          .toList();
}
