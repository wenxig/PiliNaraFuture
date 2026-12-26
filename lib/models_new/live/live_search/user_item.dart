class LiveSearchUserItemModel {
  int? uid;
  String? face;
  String? name;
  int? liveStatus;
  String? areaName;
  int? fansNum;
  int? roomid;

  LiveSearchUserItemModel.fromJson(Map<String, dynamic> json)
    : uid = int.tryParse("${json['uid'] ?? json['mid']}"),
      face = json['face'] as String?,
      name = json['name'] as String?,
      liveStatus = json['live_status'] as int?,
      areaName = json['areaName'] as String?,
      fansNum = json['fansNum'] as int?,
      roomid = json['roomid'] as int?;
}
