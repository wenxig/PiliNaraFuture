import 'package:pilinarafuture/models_new/live/live_medal_wall/uinfo_medal.dart';

class LiveContributionRankItem {
  int? uid;
  String? name;
  String? face;
  int? score;
  UinfoMedal? uinfoMedal;

  LiveContributionRankItem.fromJson(Map<String, dynamic> json)
    : uid = json['uid'] as int?,
      name = json['name'] as String?,
      face = json['face'] as String?,
      score = json['score'] as int?,
      uinfoMedal = json['uinfo']?['medal'] == null
          ? null
          : UinfoMedal.fromJson(json['uinfo']['medal'] as Map<String, dynamic>);
}
