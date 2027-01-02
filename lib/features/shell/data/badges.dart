import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/models/common/msg/msg_unread_type.dart';

Future<int?> unreadMessages(Set<MsgUnReadType> types) async {
  Future<int?> direct() async {
    if (!types.contains(MsgUnReadType.pm)) return 0;
    final value = (await MsgHttp.msgUnread()).dataOrNull;
    return value == null
        ? null
        : value.followUnread +
              value.unfollowUnread +
              value.bizMsgFollowUnread +
              value.bizMsgUnfollowUnread +
              value.unfollowPushMsg +
              value.customUnread;
  }

  Future<int?> feed() async {
    if (types.every((type) => type == MsgUnReadType.pm)) return 0;
    final value = (await MsgHttp.msgFeedUnread()).dataOrNull;
    if (value == null) return null;
    return types.fold<int>(
      0,
      (sum, type) =>
          sum +
          switch (type) {
            .reply => value.reply,
            .like => value.like,
            .at => value.at,
            .sysMsg => value.sysMsg,
            .pm => 0,
          },
    );
  }

  final (pm, rest) = await (direct(), feed()).wait;
  if (pm == null && rest == null) return null;
  return (pm ?? 0) + (rest ?? 0);
}
