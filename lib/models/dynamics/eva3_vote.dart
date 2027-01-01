import 'package:pilinarafuture/domain/json_fields.dart';

class Eva3Vote {
  Eva3VoteInfo? info;

  Eva3Vote.fromJson(Map<String, dynamic> json)
    : info = json.object('info', Eva3VoteInfo.fromJson);
}

class Eva3VoteInfo {
  String? voteId;
  String? joinNum;
  String? title;

  Eva3VoteInfo.fromJson(Map<String, dynamic> json)
    : voteId = json['vote_id'] as String?,
      joinNum = json['join_num'] as String?,
      title = json['title'] as String?;
}
