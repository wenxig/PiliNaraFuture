import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/medal.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/shield_info.dart';

class LiveInfoByUserData {
  ShieldInfo? shieldInfo;
  Medal? medal;

  LiveInfoByUserData({
    this.shieldInfo,
    this.medal,
  });

  factory LiveInfoByUserData.fromJson(Map<String, dynamic> json) =>
      LiveInfoByUserData(
        shieldInfo: json.object('shield_info', ShieldInfo.fromJson),
        medal: json.object('medal', Medal.fromJson),
      );
}
