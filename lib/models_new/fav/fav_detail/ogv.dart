class Ogv {
  String? typeName;
  int? seasonId;

  Ogv.fromJson(Map<String, dynamic> json)
    : typeName = json['type_name'],
      seasonId = json['season_id'];
}
