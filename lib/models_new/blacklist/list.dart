class BlackListItem {
  int? mid;
  int? mtime;
  String? uname;
  String? face;

  BlackListItem.fromJson(Map<String, dynamic> json)
    : mid = json['mid'] as int?,
      mtime = json['mtime'] as int?,
      uname = json['uname'] as String?,
      face = json['face'] as String?;
}
