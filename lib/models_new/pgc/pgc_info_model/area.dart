class Area {
  String? name;

  Area.fromJson(Map<String, dynamic> json) : name = json['name'] as String?;
}
