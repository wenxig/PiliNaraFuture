import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_search/room_item.dart';

class Room {
  List<LiveSearchRoomItemModel>? list;
  int? totalRoom;

  Room.fromJson(Map<String, dynamic> json)
    : list = json.objects('list', LiveSearchRoomItemModel.fromJson),
      totalRoom = json['total_room'] as int?;
}
