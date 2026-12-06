class TopicCreator {
  int? uid;
  String? face;
  String? name;

  TopicCreator.fromJson(Map<String, dynamic> json)
    : uid = json['uid'] as int?,
      face = json['face'] as String?,
      name = json['name'] as String?;
}
