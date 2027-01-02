import 'package:pilinarafuture/domain/json_fields.dart';

class Eva3User {
  Eva3UserInfo? info;

  Eva3User.fromJson(Map<String, dynamic> json)
    : info = json.object('info', Eva3UserInfo.fromJson);
}

class Eva3UserInfo {
  Eva3UserDetail? user;
  String? follower;
  String? like;
  String? desc;

  Eva3UserInfo.fromJson(Map<String, dynamic> json)
    : user = json.object('user', Eva3UserDetail.fromJson),
      follower = json['follower'] as String?,
      like = json['like'] as String?,
      desc = json['desc'] as String?;
}

class Eva3UserDetail {
  String? mid;
  String? name;
  String? face;

  Eva3UserDetail.fromJson(Map<String, dynamic> json)
    : mid = json['mid'] as String?,
      name = json['name'] as String?,
      face = json['face'] as String?;
}
