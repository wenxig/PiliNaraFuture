class GuardItem {
  int uid;
  String username;
  String face;
  int guardLevel;

  GuardItem.fromJson(Map<String, dynamic> json)
    : uid = json['uid'] as int,
      username = json['username'] as String,
      face = json['face'] as String,
      guardLevel = json['guard_level'] as int;
}
