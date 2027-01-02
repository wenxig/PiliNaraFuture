import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

class SimpleVoteInfo {
  int? choiceCnt;
  int? defaultShare;
  String? desc;
  int? endTime;
  int? status;
  int? uid;
  int? voteId;
  late int joinNum;

  SimpleVoteInfo({
    this.choiceCnt,
    this.defaultShare,
    this.desc,
    this.endTime,
    this.status,
    this.uid,
    this.voteId,
    this.joinNum = 0,
  });

  SimpleVoteInfo.fromJson(Map<String, dynamic> json) {
    choiceCnt = safeToInt(json['choice_cnt']);
    defaultShare = safeToInt(json['default_share']);
    desc = json['desc'] as String?;
    endTime = safeToInt(json['end_time']);
    status = safeToInt(json['status']);
    uid = safeToInt(json['uid']);
    voteId = safeToInt(json['vote_id']);
    joinNum = safeToInt(json['join_num']) ?? 0;
  }
}

class VoteInfo extends SimpleVoteInfo {
  String? title;
  int? ctime;
  List<int>? myVotes;
  late List<Option> options;
  int? optionsCnt;
  int? voterLevel;
  String? face;
  String? name;
  // 0 文字, 1 图片
  int? type;
  int? votePublisher;
  int? duration;
  int? onlyFansLevel;

  VoteInfo({
    super.choiceCnt,
    super.defaultShare,
    super.desc,
    super.endTime,
    super.status,
    super.uid,
    super.voteId,
    super.joinNum = 0,
    this.title,
    this.ctime,
    this.myVotes,
    List<Option>? options,
    this.optionsCnt,
    this.voterLevel,
    this.face,
    this.name,
    this.type,
    this.votePublisher,
    this.duration,
    this.onlyFansLevel,
  }) : options = options ?? <Option>[];

  VoteInfo.fromJson(Map<String, dynamic> json) : super.fromJson(json) {
    title = json['title'] as String?;
    uid = json['vote_publisher'] as int?;
    ctime = json['ctime'] as int?;
    myVotes = (json['my_votes'] as List?)?.fromCast(); // doVote
    options = json.objects('options', Option.fromJson) ?? <Option>[];
    optionsCnt = json['options_cnt'] as int?;
    voterLevel = json['voter_level'] as int?;
    face = json['face'] as String?;
    name = json['name'] as String?;
    type = json['type'] as int?;
    votePublisher = json['vote_publisher'] as int?;
  }

  factory VoteInfo.fromSeparatedJson(Map<String, dynamic> json) {
    return VoteInfo.fromJson(json['vote_info'] as Map<String, dynamic>)
      ..myVotes = (json['my_votes'] as List?)?.fromCast(); // voteInfo
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'desc': desc,
    'type': type,
    'choice_cnt': choiceCnt,
    'duration': duration,
    'options': options.map((e) => e.toJson()).toList(),
    'only_fans_level': onlyFansLevel,
    'vote_publisher': votePublisher,
    if (voteId != null) 'vote_id': voteId,
  };
}

class Option {
  int? optIdx;
  String? optDesc;
  int cnt = 0;
  String? imgUrl;

  Option({
    this.optDesc,
    this.imgUrl,
  });

  Option.fromJson(Map<String, dynamic> json) {
    optIdx = json['opt_idx'] as int?;
    optDesc = json['opt_desc'] as String?;
    cnt = json['cnt'] as int? ?? 0;
    imgUrl = json['img_url'] as String?;
  }

  Map<String, dynamic> toJson() => {
    'opt_desc': optDesc,
    'img_url': imgUrl,
  };
}
