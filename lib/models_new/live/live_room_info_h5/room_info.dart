class RoomInfo {
  int? uid;
  final int? roomId;
  final int? parentAreaId;
  final String? parentAreaName;
  String? title;
  String? cover;
  String? appBackground;

  RoomInfo.fromJson(Map<String, dynamic> json)
    : roomId = json['room_id'],
      parentAreaId = json['parent_area_id'],
      parentAreaName = json['parent_area_name'],
      uid = json['uid'] as int?,
      title = json['title'] as String?,
      cover = json['cover'] as String?,
      appBackground = json['app_background'] as String?;
}
