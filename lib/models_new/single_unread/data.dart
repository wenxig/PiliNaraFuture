class SingleUnreadData {
  int unfollowUnread;
  int followUnread;
  int unfollowPushMsg;
  int dustbinPushMsg;
  int dustbinUnread;
  int bizMsgUnfollowUnread;
  int bizMsgFollowUnread;
  int customUnread;

  SingleUnreadData.fromJson(Map<String, dynamic> json)
    : unfollowUnread = json['unfollow_unread'] as int? ?? 0,
      followUnread = json['follow_unread'] as int? ?? 0,
      unfollowPushMsg = json['unfollow_push_msg'] as int? ?? 0,
      dustbinPushMsg = json['dustbin_push_msg'] as int? ?? 0,
      dustbinUnread = json['dustbin_unread'] as int? ?? 0,
      bizMsgUnfollowUnread = json['biz_msg_unfollow_unread'] as int? ?? 0,
      bizMsgFollowUnread = json['biz_msg_follow_unread'] as int? ?? 0,
      customUnread = json['custom_unread'] as int? ?? 0;
}
