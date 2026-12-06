import 'package:pilinarafuture/models_new/pgc/pgc_timeline/result.dart';

class PgcTimeline {
  List<TimelineResult>? result;

  PgcTimeline.fromJson(Map<String, dynamic> json)
    : result = (json['result'] as List<dynamic>?)
          ?.map((e) => TimelineResult.fromJson(e as Map<String, dynamic>))
          .toList();
}
