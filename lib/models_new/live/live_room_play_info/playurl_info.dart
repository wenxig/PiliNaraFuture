import 'package:pilinarafuture/models_new/live/live_room_play_info/playurl.dart';

class PlayurlInfo {
  Playurl? playurl;

  PlayurlInfo.fromJson(Map<String, dynamic> json)
    : playurl = json['playurl'] == null
          ? null
          : Playurl.fromJson(json['playurl'] as Map<String, dynamic>);
}
