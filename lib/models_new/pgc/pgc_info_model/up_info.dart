class UpInfo {
  String? avatar;
  int? mid;
  String? uname;

  UpInfo.fromJson(Map<String, dynamic> json)
    : avatar = json['avatar'] as String?,
      mid = json['mid'] as int?,
      uname = json['uname'] as String?;
}
