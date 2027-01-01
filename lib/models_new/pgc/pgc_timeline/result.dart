import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_timeline/episode.dart';

class TimelineResult {
  String? date;
  int? dateTs;
  int? dayOfWeek;
  List<Episode>? episodes;
  int? isToday;

  TimelineResult.fromJson(Map<String, dynamic> json)
    : date = json['date'] as String?,
      dateTs = json['date_ts'] as int?,
      dayOfWeek = json['day_of_week'] as int?,
      episodes = json.objects('episodes', Episode.fromJson),
      isToday = json['is_today'] as int?;

  void addAll(TimelineResult other) {
    if (dateTs == other.dateTs) {
      if (other.episodes case final list?) {
        (episodes ??= <Episode>[]).addAll(list);
      }
    }
  }
}
