import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/bubble/tribee_info.dart';

class BaseInfo {
  TribeInfo? tribeInfo;
  bool? isJoined;

  BaseInfo({this.tribeInfo, this.isJoined});

  factory BaseInfo.fromJson(Map<String, dynamic> json) => BaseInfo(
    tribeInfo: json.object('tribee_info', TribeInfo.fromJson),
    isJoined: json['is_joined'] as bool?,
  );
}
