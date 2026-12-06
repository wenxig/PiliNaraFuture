class UpowerRankInfo {
  int? mid;
  String? nickname;
  String? avatar;
  int? day;

  UpowerRankInfo.fromJson(Map<String, dynamic> json)
    : mid = json['mid'] as int?,
      nickname = json['nickname'] as String?,
      avatar = json['avatar'] as String?,
      day = json['day'] as int?;
}
