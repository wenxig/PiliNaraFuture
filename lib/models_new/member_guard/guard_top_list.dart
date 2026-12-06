class GuardItem {
  int uid;
  String username;
  String face;
  int guardLevel;

  GuardItem.fromJson(Map<String, dynamic> json)
    : uid = json['uid'],
      username = json['username'],
      face = json['face'],
      guardLevel = json['guard_level'];
}
