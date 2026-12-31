import 'package:pilinarafuture/models_new/live/live_superchat/item.dart';

class SuperChatData {
  List<SuperChatItem>? list;

  SuperChatData.fromJson(
    Map<String, dynamic> json,
    int roomId, {
    required bool showMedal,
  }) : list = (json['list'] as List<dynamic>?)
           ?.map(
             (e) => SuperChatItem.fromJson(
               e as Map<String, dynamic>,
               roomId,
               showMedal: showMedal,
             ),
           )
           .toList();
}
