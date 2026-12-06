class MsgFeedUnreadData {
  int at;
  int like;
  int reply;
  int sysMsg;

  MsgFeedUnreadData.fromJson(Map<String, dynamic> json)
    : at = json['at'] ?? 0,
      like = json['like'] ?? 0,
      reply = json['reply'] ?? 0,
      sysMsg = json['sys_msg'] ?? 0;
}
