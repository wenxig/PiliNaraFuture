class LiveSecondTag {
  String? name;
  String? sortType;

  LiveSecondTag.fromJson(Map json)
    : name = json['name'],
      sortType = json['sort_type'];
}
