import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_search/room.dart';
import 'package:pilinarafuture/models_new/live/live_search/user.dart';

class LiveSearchData {
  Room? room;
  User? user;

  LiveSearchData.fromJson(Map<String, dynamic> json)
    : room = json.object('room', Room.fromJson),
      user = json.object('user', User.fromJson);
}
