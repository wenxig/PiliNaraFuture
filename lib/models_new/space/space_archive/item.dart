import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models/model_video.dart';
import 'package:pilinarafuture/models_new/space/space_archive/badge.dart';
import 'package:pilinarafuture/models_new/space/space_archive/history.dart';
import 'package:pilinarafuture/models_new/space/space_archive/season.dart';

class SpaceArchiveItem extends BaseSimpleVideoItemModel {
  String? uri;
  String? param;
  String? goto;
  String? length;
  bool? isSteins;
  bool? isCooperation;
  bool? isPgc;
  bool? isPugv;
  String? publishTimeText;
  List<Badge>? badges;
  SpaceArchiveSeason? season;
  History? history;
  String? styles;
  String? label;

  SpaceArchiveItem.fromJson(Map<String, dynamic> json) {
    title = json['title'] as String;
    cover = json['cover'] as String?;
    uri = json['uri'] as String?;
    param = json['param'] as String?;
    goto = json['goto'] as String?;
    length = json['length'] as String?;
    duration = json['duration'] as int? ?? -1;
    isSteins = json['is_steins'] as bool?;
    isCooperation = json['is_cooperation'] as bool?;
    isPgc = json['is_pgc'] as bool?;
    isPugv = json['is_pugv'] as bool?;
    bvid = json['bvid'] as String?;
    cid = json['first_cid'] as int?;
    publishTimeText = json['publish_time_text'] as String?;
    badges = json.objects('badges', Badge.fromJson);
    history = json.object('history', History.fromJson);
    season = json.object('season', SpaceArchiveSeason.fromJson);
    stat = PlayStat.fromJson(json);
    owner = Owner(mid: 0, name: json['author'] as String?);
    styles = json['styles'] as String?;
    label = json['label'] as String?;
  }
}
