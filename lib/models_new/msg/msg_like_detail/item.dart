import 'package:pilinarafuture/models_new/msg/msg_like_detail/user.dart';

class MsgLikeDetailItem {
  MsgLikeDetailUser? user;
  int? likeTime;

  MsgLikeDetailItem.fromJson(Map<String, dynamic> json)
    : user = json['user'] == null
          ? null
          : MsgLikeDetailUser.fromJson(json['user'] as Map<String, dynamic>),
      likeTime = json['like_time'] as int?;
}
