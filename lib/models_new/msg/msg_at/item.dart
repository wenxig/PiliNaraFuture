import 'package:pilinarafuture/models_new/msg/msg_at/content.dart';
import 'package:pilinarafuture/models_new/msg/msg_at/user.dart';

class MsgAtItem {
  int? id;
  User? user;
  MsgAtContent? item;
  int? atTime;

  MsgAtItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int?,
      user = json['user'] == null
          ? null
          : User.fromJson(json['user'] as Map<String, dynamic>),
      item = json['item'] == null
          ? null
          : MsgAtContent.fromJson(json['item'] as Map<String, dynamic>),
      atTime = json['at_time'] as int?;
}
