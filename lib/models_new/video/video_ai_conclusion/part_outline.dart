class PartOutline {
  int? timestamp;
  String? content;

  PartOutline.fromJson(Map<String, dynamic> json)
    : timestamp = json['timestamp'] as int?,
      content = json['content'] as String?;
}
