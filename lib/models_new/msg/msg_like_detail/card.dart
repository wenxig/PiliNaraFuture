class MsgLikeDetailCard {
  String? business;
  String? title;

  MsgLikeDetailCard.fromJson(Map<String, dynamic> json)
    : business = json['business'] as String?,
      title = json['title'] as String?;
}
