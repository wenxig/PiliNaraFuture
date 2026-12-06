class Eva3User {
  Eva3UserInfo? info;

  Eva3User.fromJson(Map<String, dynamic> json)
    : info = json['info'] == null
          ? null
          : Eva3UserInfo.fromJson(json['info'] as Map<String, dynamic>);
}

class Eva3UserInfo {
  Eva3UserDetail? user;
  String? follower;
  String? like;
  String? desc;

  Eva3UserInfo.fromJson(Map<String, dynamic> json)
    : user = json['user'] == null
          ? null
          : Eva3UserDetail.fromJson(json['user']),
      follower = json['follower'],
      like = json['like'],
      desc = json['desc'];
}

class Eva3UserDetail {
  String? mid;
  String? name;
  String? face;

  Eva3UserDetail.fromJson(Map<String, dynamic> json)
    : mid = json['mid'],
      name = json['name'],
      face = json['face'];
}
