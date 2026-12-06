class CategoryList {
  String? id;
  String? name;
  int? type;

  CategoryList.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String?,
      name = json['name'] as String?,
      type = json['type'] as int?;
}
