class VideoTagItem {
  int? tagId;
  String? tagName;
  String? tagType;
  String? musicId;

  VideoTagItem.fromJson(Map<String, dynamic> json)
    : tagId = json["tag_id"] as int?,
      tagName = json["tag_name"] as String?,
      tagType = json["tag_type"] as String?,
      musicId = json["music_id"] as String?;
}
