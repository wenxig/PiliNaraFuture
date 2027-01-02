import 'package:pilinarafuture/utils/parse_int.dart';

class SpaceSsMeta {
  String? cover;
  String? name;
  int? ptime;
  int? total;
  int? seasonId;
  int? seriesId;

  SpaceSsMeta.fromJson(Map<String, dynamic> json)
    : cover = json["cover"] as String?,
      name = json["name"] as String?,
      ptime = json["ptime"] as int?,
      total = json["total"] as int?,
      seasonId = safeToInt(json["season_id"]),
      seriesId = safeToInt(json["series_id"]);
}
