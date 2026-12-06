import 'package:pilinarafuture/models_new/live/live_search/room_item.dart';

class Room {
  List<LiveSearchRoomItemModel>? list;
  int? totalRoom;

  Room.fromJson(Map<String, dynamic> json)
    : list = (json['list'] as List<dynamic>?)
          ?.map(
            (e) => LiveSearchRoomItemModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      totalRoom = json['total_room'] as int?;
}
