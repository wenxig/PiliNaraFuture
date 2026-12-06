class Likes {
  int? likeNum;
  String? skrTip;

  Likes.fromJson(Map<String, dynamic> json)
    : likeNum = json['like_num'] as int?,
      skrTip = json['skr_tip'] as String?;
}
