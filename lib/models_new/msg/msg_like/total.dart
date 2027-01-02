import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/cursor.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/item.dart';

class Total {
  Cursor? cursor;
  List<MsgLikeItem>? items;

  Total.fromJson(Map<String, dynamic> json)
    : cursor = json.object('cursor', Cursor.fromJson),
      items = json.objects('items', MsgLikeItem.fromJson);
}
