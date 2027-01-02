import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/user.dart';

class MsgLikeDetailItem {
  MsgLikeDetailUser? user;
  int? likeTime;

  MsgLikeDetailItem.fromJson(Map<String, dynamic> json)
    : user = json.object('user', MsgLikeDetailUser.fromJson),
      likeTime = json['like_time'] as int?;
}
