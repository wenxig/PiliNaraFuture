class LiveSecondTag {
  String? name;
  String? sortType;

  LiveSecondTag.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String?,
      sortType = json['sort_type'] as String?;
}
