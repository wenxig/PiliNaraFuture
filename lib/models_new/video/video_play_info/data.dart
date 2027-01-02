import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/dm_mask.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/interaction.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle_info.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/view_point.dart';

class PlayInfoData {
  int? lastPlayCid;
  int? lastPlayTime;
  SubtitleInfo? subtitle;
  List<ViewPoint>? viewPoints;
  Interaction? interaction;
  DmMask? dmMask;

  PlayInfoData.fromJson(Map<String, dynamic> json)
    : lastPlayCid = json['last_play_cid'] as int?,
      lastPlayTime =
          (json['last_play_time'] as int?) ??
          json['play_view_business_info']?['user_status']?['watch_progress']?['current_watch_progress']
              as int?,
      subtitle = json.object('subtitle', SubtitleInfo.fromJson),
      viewPoints = json.objects('view_points', ViewPoint.fromJson),
      interaction = json.object('interaction', Interaction.fromJson),
      dmMask = DmMask.fromJsonOrNull(json['dm_mask']);
}
