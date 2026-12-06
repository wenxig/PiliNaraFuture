import 'package:pilinarafuture/models_new/later/season.dart';

class Bangumi {
  int? epId;
  Season? season;

  Bangumi.fromJson(Map<String, dynamic> json)
    : epId = json['ep_id'] as int?,
      season = json['season'] == null
          ? null
          : Season.fromJson(json['season'] as Map<String, dynamic>);
}
