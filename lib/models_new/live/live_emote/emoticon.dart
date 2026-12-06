class Emoticon {
  String? emoji;
  String? url;
  int? width;
  int? height;
  String? emoticonUnique;

  Emoticon.fromJson(Map<String, dynamic> json)
    : emoji = json['emoji'] as String?,
      url = json['url'] as String?,
      width = json['width'] as int?,
      height = json['height'] as int?,
      emoticonUnique = json['emoticon_unique'] as String?;
}
