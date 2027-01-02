import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/playurl.dart';

class PlayurlInfo {
  Playurl? playurl;

  PlayurlInfo.fromJson(Map<String, dynamic> json)
    : playurl = json.object('playurl', Playurl.fromJson);
}
