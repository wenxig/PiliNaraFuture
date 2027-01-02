import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/base_info.dart';

class AnchorInfo {
  BaseInfo? baseInfo;

  AnchorInfo.fromJson(Map<String, dynamic> json)
    : baseInfo = json.object('base_info', BaseInfo.fromJson);
}
