import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_at/content.dart';
import 'package:pilinarafuture/models_new/msg/msg_at/user.dart';

class MsgAtItem {
  int? id;
  User? user;
  MsgAtContent? item;
  int? atTime;

  MsgAtItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int?,
      user = json.object('user', User.fromJson),
      item = json.object('item', MsgAtContent.fromJson),
      atTime = json['at_time'] as int?;
}
