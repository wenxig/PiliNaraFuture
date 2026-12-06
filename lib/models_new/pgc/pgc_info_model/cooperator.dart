class Cooperator {
  int? mid;
  String? avatar;
  String? nickName;
  String? role;

  Cooperator.fromJson(Map<String, dynamic> json)
    : mid = json['mid'] as int?,
      avatar = json['avatar'] as String?,
      nickName = json['nick_name'] as String?,
      role = json['role'] as String?;
}
