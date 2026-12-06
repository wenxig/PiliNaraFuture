import 'package:pilinarafuture/models_new/live/live_dm_block/shield_info.dart';

class LiveDmBlockData {
  ShieldInfo? shieldInfo;

  LiveDmBlockData.fromJson(Map<String, dynamic> json)
    : shieldInfo = json['shield_info'] == null
          ? null
          : ShieldInfo.fromJson(json['shield_info'] as Map<String, dynamic>);
}
