class LiveSecondTag {
  String? name;
  String? sortType;

  LiveSecondTag.fromJson(Map<String, dynamic> json)
    : name = json['name'],
      sortType = json['sort_type'];
}
