import 'package:pilinarafuture/models/horizontal_video_model.dart';
import 'package:pilinarafuture/models/model_video.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

class VListItemModel extends HorizontalVideoModel {
  VListItemModel.fromJson(Map<String, dynamic> json) {
    cover = json['pic'] as String?;
    desc = json['description'] as String?;
    title = json['title'] as String;
    pubdate = json['created'] as int?;
    if (json['length'] != null) {
      duration = DurationUtils.parseDuration(json['length'] as String?);
    }
    aid = json['aid'] as int?;
    bvid = json['bvid'] as String?;
    stat = VListStat.fromJson(json);
    owner = VListOwner.fromJson(json);
    if (json['is_lesson_video'] == 1) {
      isPugv = true;
      badge = '课堂';
    } else if (json['is_charging_arc'] == true) {
      badge = '充电专属';
    } else if (json['is_union_video'] == 1) {
      badge = '合作';
    }
    seasonId = json['season_id'] as int?;
    redirectUrl = json['jump_url'] as String?;
    final position = json['playback_position'] as num?; // percent
    if (position != null) {
      if (position == 100) {
        progress = -1;
      } else {
        progress = ((position / 100) * duration).round();
      }
    }
  }
}

class VListOwner extends BaseOwner {
  VListOwner.fromJson(Map<String, dynamic> json) {
    mid = json["mid"] as int?;
    name = json["author"] as String?;
  }
}

class VListStat extends BaseStat {
  VListStat.fromJson(Map<String, dynamic> json) {
    view = json["play"] as int?;
    danmu = json['video_review'] as int?;
  }
}
