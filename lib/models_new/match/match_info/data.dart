import 'package:pilinarafuture/models_new/match/match_info/contest.dart';

class MatchInfoData {
  MatchContest? contest;

  MatchInfoData.fromJson(Map<String, dynamic> json)
    : contest = json['contest'] == null
          ? null
          : MatchContest.fromJson(json['contest'] as Map<String, dynamic>);
}
