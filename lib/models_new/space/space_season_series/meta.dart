class SpaceSsMeta {
  String? cover;
  String? name;
  int? ptime;
  int? total;
  dynamic seasonId;
  dynamic seriesId;

  SpaceSsMeta.fromJson(Map<String, dynamic> json)
    : cover = json["cover"],
      name = json["name"],
      ptime = json["ptime"],
      total = json["total"],
      seasonId = json["season_id"],
      seriesId = json["series_id"];
}
