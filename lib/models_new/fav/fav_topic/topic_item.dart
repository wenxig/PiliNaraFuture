class FavTopicItem {
  int? id;
  String? name;

  FavTopicItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int?,
      name = json['name'] as String?;
}
