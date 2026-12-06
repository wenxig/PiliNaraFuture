class MsgLikeDetailUser {
  int? mid;
  String? nickname;
  String? avatar;

  MsgLikeDetailUser.fromJson(Map<String, dynamic> json)
    : mid = json['mid'] as int?,
      nickname = json['nickname'] as String?,
      avatar = json['avatar'] as String?;
}
