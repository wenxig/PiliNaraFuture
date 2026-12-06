class WatchedShow {
  String? textLarge;

  WatchedShow.fromJson(Map<String, dynamic> json)
    : textLarge = json['text_large'] as String?;
}
