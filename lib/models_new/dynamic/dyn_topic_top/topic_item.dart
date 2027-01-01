class TopicItem {
  int id;
  String name;
  int view;
  int discuss;
  int fav;
  int like;
  String? description;
  bool? isFav;
  bool? isLike;

  TopicItem({
    required this.id,
    required this.name,
    required this.view,
    required this.discuss,
    required this.fav,
    required this.like,
    this.description,
    this.isFav,
    this.isLike,
  });

  factory TopicItem.fromJson(Map<String, dynamic> json) => TopicItem(
    id: json['id'] as int,
    name: json['name'] as String,
    view: json['view'] as int? ?? 0,
    discuss: json['discuss'] as int? ?? 0,
    fav: json['fav'] as int? ?? 0,
    like: json['like'] as int? ?? 0,
    description: json['description'] as String?,
    isFav: json['is_fav'] as bool?,
    isLike: json['is_like'] as bool?,
  );
}
