import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/match/match_info/contest.dart';

class MatchInfoData {
  MatchContest? contest;

  MatchInfoData.fromJson(Map<String, dynamic> json)
    : contest = json.object('contest', MatchContest.fromJson);
}
