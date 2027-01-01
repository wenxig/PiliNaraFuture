import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/medal_info.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/uinfo_medal.dart';

class MedalWallItem {
  MedalInfo? medalInfo;
  String? targetName;
  String? targetIcon;
  String? link;
  int? liveStatus;
  int? official;
  UinfoMedal? uinfoMedal;

  MedalWallItem.fromJson(Map<String, dynamic> json)
    : medalInfo = json.object('medal_info', MedalInfo.fromJson),
      targetName = json['target_name'] as String?,
      targetIcon = json['target_icon'] as String?,
      link = json['link'] as String?,
      liveStatus = json['live_status'] as int?,
      official = json['official'] as int?,
      uinfoMedal = json.object('uinfo_medal', UinfoMedal.fromJson);
}
