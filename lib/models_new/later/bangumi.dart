import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/later/season.dart';

class Bangumi {
  int? epId;
  Season? season;

  Bangumi.fromJson(Map<String, dynamic> json)
    : epId = json['ep_id'] as int?,
      season = json.object('season', Season.fromJson);
}
