import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/item.dart';

class MedalWallData {
  List<MedalWallItem>? list;
  int? count;
  String? name;
  String? icon;

  MedalWallData.fromJson(Map<String, dynamic> json)
    : list = json.objects('list', MedalWallItem.fromJson),
      count = json['count'] as int?,
      name = json['name'] as String?,
      icon = json['icon'] as String?;
}
