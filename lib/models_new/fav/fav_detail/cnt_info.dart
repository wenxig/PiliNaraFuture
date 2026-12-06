class CntInfo {
  int? play;
  int? danmaku;

  CntInfo.fromJson(Map<String, dynamic> json)
    : play = json['play'] as int?,
      danmaku = json['danmaku'] as int?;
}
