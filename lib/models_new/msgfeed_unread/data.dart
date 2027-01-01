class MsgFeedUnreadData {
  int at;
  int like;
  int reply;
  int sysMsg;

  MsgFeedUnreadData.fromJson(Map<String, dynamic> json)
    : at = json['at'] as int? ?? 0,
      like = json['like'] as int? ?? 0,
      reply = json['reply'] as int? ?? 0,
      sysMsg = json['sys_msg'] as int? ?? 0;
}
