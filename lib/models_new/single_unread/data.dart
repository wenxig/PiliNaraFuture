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
    : unfollowUnread = json['unfollow_unread'] ?? 0,
      followUnread = json['follow_unread'] ?? 0,
      unfollowPushMsg = json['unfollow_push_msg'] ?? 0,
      dustbinPushMsg = json['dustbin_push_msg'] ?? 0,
      dustbinUnread = json['dustbin_unread'] ?? 0,
      bizMsgUnfollowUnread = json['biz_msg_unfollow_unread'] ?? 0,
      bizMsgFollowUnread = json['biz_msg_follow_unread'] ?? 0,
      customUnread = json['custom_unread'] ?? 0;
}
