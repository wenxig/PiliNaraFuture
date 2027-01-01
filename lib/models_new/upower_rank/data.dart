import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/upower_rank/level_info.dart';
import 'package:pilinarafuture/models_new/upower_rank/rank_info.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

class UpowerRankData {
  List<UpowerRankInfo>? rankInfo;
  int? privilegeType;
  List<int>? tabs;
  List<LevelInfo>? levelInfo;

  UpowerRankData.fromJson(Map<String, dynamic> json)
    : rankInfo = json.objects('rank_info', UpowerRankInfo.fromJson),
      privilegeType = json['privilege_type'] as int?,
      tabs = (json['tabs'] as List?)?.fromCast(),
      levelInfo = json.objects('level_info', LevelInfo.fromJson);
}
