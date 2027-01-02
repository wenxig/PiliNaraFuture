import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/content.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/user.dart';

class MsgLikeItem {
  int? id;
  List<User>? users;
  MsgLikeContent? item;
  int? counts;
  int? likeTime;
  int? noticeState;

  MsgLikeItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int?,
      users = json.objects('users', User.fromJson),
      item = json.object('item', MsgLikeContent.fromJson),
      counts = json['counts'] as int?,
      likeTime = json['like_time'] as int?,
      noticeState = json['notice_state'] as int?;
}
