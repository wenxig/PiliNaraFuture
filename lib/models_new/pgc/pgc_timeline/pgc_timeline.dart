import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_timeline/result.dart';

class PgcTimeline {
  List<TimelineResult>? result;

  PgcTimeline.fromJson(Map<String, dynamic> json)
    : result = json.objects('result', TimelineResult.fromJson);
}
