import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_reply/cursor.dart';
import 'package:pilinarafuture/models_new/msg/msg_reply/item.dart';

class MsgReplyData {
  Cursor? cursor;
  List<MsgReplyItem>? items;
  int? lastViewAt;

  MsgReplyData.fromJson(Map<String, dynamic> json)
    : cursor = json.object('cursor', Cursor.fromJson),
      items = json.objects('items', MsgReplyItem.fromJson),
      lastViewAt = json['last_view_at'] as int?;
}
