import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_reply/content.dart';
import 'package:pilinarafuture/models_new/msg/msg_reply/user.dart';

class MsgReplyItem {
  int? id;
  User? user;
  MsgReplyContent? item;
  int? counts;
  int? isMulti;
  int? replyTime;

  MsgReplyItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int?,
      user = json.object('user', User.fromJson),
      item = json.object('item', MsgReplyContent.fromJson),
      counts = json['counts'] as int?,
      isMulti = json['is_multi'] as int?,
      replyTime = json['reply_time'] as int?;
}
