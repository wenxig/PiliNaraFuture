import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_at/cursor.dart';
import 'package:pilinarafuture/models_new/msg/msg_at/item.dart';

class MsgAtData {
  Cursor? cursor;
  List<MsgAtItem>? items;

  MsgAtData.fromJson(Map<String, dynamic> json)
    : cursor = json.object('cursor', Cursor.fromJson),
      items = json.objects('items', MsgAtItem.fromJson);
}
