class MsgLikeDetailPage {
  bool? isEnd;

  MsgLikeDetailPage.fromJson(Map<String, dynamic> json)
    : isEnd = json['is_end'] as bool?;
}
