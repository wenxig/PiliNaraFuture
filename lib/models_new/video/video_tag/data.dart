class VideoTagItem {
  int? tagId;
  String? tagName;
  String? tagType;
  String? musicId;

  VideoTagItem.fromJson(Map<String, dynamic> json)
    : tagId = json["tag_id"],
      tagName = json["tag_name"],
      tagType = json["tag_type"],
      musicId = json["music_id"];
}
