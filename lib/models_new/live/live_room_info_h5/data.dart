import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/watched_show.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/anchor_info.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/room_info.dart';

class RoomInfoH5Data {
  final int? likes;
  RoomInfo? roomInfo;
  AnchorInfo? anchorInfo;
  WatchedShow? watchedShow;

  RoomInfoH5Data({
    this.likes,
    this.roomInfo,
    this.anchorInfo,
    this.watchedShow,
  });

  factory RoomInfoH5Data.fromJson(Map<String, dynamic> json) => RoomInfoH5Data(
    likes: json['like_info_v3']?['total_likes'] as int?,
    roomInfo: json.object('room_info', RoomInfo.fromJson),
    anchorInfo: json.object('anchor_info', AnchorInfo.fromJson),
    watchedShow: json.object('watched_show', WatchedShow.fromJson),
  );
}
