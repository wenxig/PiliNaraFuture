import 'package:pilinarafuture/models_new/live/live_feed_index/watched_show.dart';

class LiveSearchRoomItemModel {
  int? roomid;
  String? cover;
  String? title;
  String? name;
  String? face;
  WatchedShow? watchedShow;

  LiveSearchRoomItemModel.fromJson(Map<String, dynamic> json)
    : roomid = json['roomid'] as int?,
      cover = json['cover'] as String?,
      title = json['title'] as String?,
      name = json['name'] as String?,
      face = json['face'] as String?,
      watchedShow = json['watched_show'] == null
          ? null
          : WatchedShow.fromJson(
              json['watched_show'] as Map<String, dynamic>,
            );
}
