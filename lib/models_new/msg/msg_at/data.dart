import 'package:pilinarafuture/models_new/msg/msg_at/cursor.dart';
import 'package:pilinarafuture/models_new/msg/msg_at/item.dart';

class MsgAtData {
  Cursor? cursor;
  List<MsgAtItem>? items;

  MsgAtData.fromJson(Map<String, dynamic> json)
    : cursor = json['cursor'] == null
          ? null
          : Cursor.fromJson(json['cursor'] as Map<String, dynamic>),
      items = (json['items'] as List<dynamic>?)
          ?.map((e) => MsgAtItem.fromJson(e as Map<String, dynamic>))
          .toList();
}
