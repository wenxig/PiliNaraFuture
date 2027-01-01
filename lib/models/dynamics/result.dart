import 'dart:convert';

import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/dynamics/article_content_model.dart';
import 'package:pilinarafuture/models/dynamics/emoji.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/watched_show.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/parse_bool.dart';
import 'package:pilinarafuture/utils/parse_int.dart';
import 'package:pilinarafuture/utils/parse_string.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';

export 'package:pilinarafuture/models/dynamics/emoji.dart';

class DynamicsDataModel {
  bool? hasMore;
  List<DynamicItemModel>? items;
  String? offset;
  int? total;
  bool? loadNext;

  DynamicsDataModel.fromJson(
    Map<String, dynamic> json, {
    bool Function(DynamicItemModel)? include,
  }) {
    hasMore = json['has_more'] as bool?;
    if (json['items'] case final List<dynamic> rows when rows.isNotEmpty) {
      final result = <DynamicItemModel>[];
      for (final row in rows) {
        final item = DynamicItemModel.fromJson(row as Map<String, dynamic>);
        if (include == null || include(item)) result.add(item);
      }
      items = result;
      if (result.isEmpty) loadNext = hasMore;
    }
    offset = json['offset'] as String?;
    total = safeToInt(json['total']);
  }
}

// 单个动态
class DynamicItemModel {
  Basic? basic;
  Object? idStr;
  late ItemModulesModel modules;

  DynamicItemModel? orig;
  String? type;
  bool? visible;

  // opus
  Fallback? fallback;

  DynamicItemModel.fromJson(Map<String, dynamic> json) {
    if (json['basic'] != null) {
      basic = Basic.fromJson(json['basic'] as Map<String, dynamic>);
    }
    idStr = json['id_str'];
    modules = json['modules'] == null
        ? ItemModulesModel()
        : ItemModulesModel.fromJson(json['modules'] as Map<String, dynamic>);
    if (json['orig'] != null) {
      orig = DynamicItemModel.fromJson(json['orig'] as Map<String, dynamic>);
    }
    type = json['type'] as String?;
    visible = json['visible'] as bool?;
  }

  DynamicItemModel.fromOpusJson(Map<String, dynamic> json) {
    if (json['item']?['basic'] != null) {
      basic = Basic.fromJson(json['item']['basic'] as Map<String, dynamic>);
    }
    idStr = json['item']?['id_str'];
    if (json['item']?['modules'] case List<dynamic> list) {
      modules = ItemModulesModel.fromOpusJson(list);
    } else {
      modules = ItemModulesModel();
    }

    if (json['fallback'] != null) {
      fallback = Fallback.fromJson(json['fallback'] as Map<String, dynamic>);
    }
  }

  bool get hasNoPrivilegeDynamic =>
      (basic?.isOnlyFans ?? false) &&
      modules.moduleDynamic?.major?.type == 'MAJOR_TYPE_BLOCKED' &&
      modules.moduleDynamic?.major?.blocked != null;

  bool get hasOnlyFansVideoBadge =>
      (basic?.isOnlyFans ?? false) &&
      type == 'DYNAMIC_TYPE_AV' &&
      modules.moduleDynamic?.major?.archive?.badge?.text == '充电专属';

  bool get hasDynVideoBadge =>
      modules.moduleDynamic?.major?.archive?.badge?.text == '动态视频';
}

class Fallback {
  String? id;

  Fallback.fromJson(Map<String, dynamic> json) : id = json['id'] as String?;
}

// 单个动态详情
class ItemModulesModel {
  ItemModulesModel();

  ModuleAuthorModel? moduleAuthor;
  ModuleStatModel? moduleStat;
  ModuleTag? moduleTag; // 也做opus的title用

  // 动态
  ModuleDynamicModel? moduleDynamic;
  // ModuleInterModel? moduleInter;
  ModuleInteraction? moduleInteraction;
  ModuleDispute? moduleDispute;

  // 专栏
  ModuleTop? moduleTop;
  ModuleCollection? moduleCollection;
  List<ModuleTag>? moduleExtend; // opus的tag
  List<ArticleContentModel>? moduleContent;
  ModuleBlocked? moduleBlocked;
  ModuleFold? moduleFold;
  ModuleTribee? moduleTribee;

  ItemModulesModel.fromJson(Map<String, dynamic> json) {
    moduleAuthor = json.object('module_author', ModuleAuthorModel.fromJson);
    moduleDynamic = json.object('module_dynamic', ModuleDynamicModel.fromJson);
    moduleStat = json.object('module_stat', ModuleStatModel.fromJson);
    moduleTag = json.object('module_tag', ModuleTag.fromJson);
    moduleFold = json.object('module_fold', ModuleFold.fromJson);
    moduleInteraction = json.object(
      'module_interaction',
      ModuleInteraction.fromJson,
    );
    moduleDispute = json.object('module_dispute', ModuleDispute.fromJson);
  }

  ItemModulesModel.fromOpusJson(List<dynamic> json) {
    for (final i in json.cast<Map<String, dynamic>>()) {
      switch (i['module_type']) {
        case 'MODULE_TYPE_TOP':
          moduleTop = i.object('module_top', ModuleTop.fromJson);
          break;
        case 'MODULE_TYPE_TITLE':
          moduleTag = i.object('module_title', ModuleTag.fromJson);
          break;
        case 'MODULE_TYPE_COLLECTION':
          moduleCollection = i.object(
            'module_collection',
            ModuleCollection.fromJson,
          );
          break;
        case 'MODULE_TYPE_AUTHOR':
          moduleAuthor = i.object('module_author', ModuleAuthorModel.fromJson);
          break;
        case 'MODULE_TYPE_CONTENT':
          moduleContent = (i['module_content']?['paragraphs'] as List?)
              ?.map(
                (i) => ArticleContentModel.fromJson(i as Map<String, dynamic>),
              )
              .toList();
          break;
        case 'MODULE_TYPE_BLOCKED':
          moduleBlocked = i.object('module_blocked', ModuleBlocked.fromJson);
          break;
        case 'MODULE_TYPE_EXTEND':
          moduleExtend = (i['module_extend']?['items'] as List?)
              ?.map((i) => ModuleTag.fromJson(i as Map<String, dynamic>))
              .toList();
          break;
        case 'MODULE_TYPE_STAT':
          moduleStat = i.object('module_stat', ModuleStatModel.fromJson);
          break;
        case 'MODULE_TYPE_TRIBEE':
          moduleTribee = i.object('module_tribee', ModuleTribee.fromJson);
          break;
      }
    }
  }
}

class ModuleTribee {
  List<Tribee>? items;

  ModuleTribee.fromJson(Map<String, dynamic> json) {
    items = json.objects('items', Tribee.fromJson);
  }
}

class Tribee {
  String? tribeeId;
  String? name;
  String? suffix;
  String? faceUrl;
  String? jumpUrl;
  String? dynCountText;
  String? latestTimeText;

  Tribee.fromJson(Map<String, dynamic> json) {
    tribeeId = json['tribee_id'] as String?;
    name = json['name'] as String?;
    suffix = json['suffix'] as String?;
    faceUrl = json['face_url'] as String?;
    jumpUrl = json['jump_url'] as String?;
    dynCountText = json['dyn_count_text'] as String?;
    latestTimeText = json['latest_time_text'] as String?;
  }
}

class ModuleDispute {
  String? title;
  String? desc;
  String? jumpUrl;

  ModuleDispute.fromJson(Map<String, dynamic> json) {
    title = json['title'] as String?;
    desc = json['desc'] as String?;
    jumpUrl = json['jump_url'] as String?;
  }
}

class ModuleInteraction {
  List<ModuleInteractionItem>? items;

  ModuleInteraction.fromJson(Map<String, dynamic> json) {
    items = json.objects('items', ModuleInteractionItem.fromJson);
  }
}

class ModuleInteractionItem {
  int? type;
  DynamicDescModel? desc;

  VideoReplyPreview? preview;

  ModuleInteractionItem.fromJson(Map<String, dynamic> json) {
    type = json['type'] as int?;
    desc = json.object('desc', DynamicDescModel.fromJson);
    if (type != 1) return;
    final nodes = desc?.richTextNodes ?? const <RichTextNodeItem>[];
    final first = nodes.firstOrNull;
    final hasAuthor = first?.type == 'RICH_TEXT_NODE_TYPE_AT';
    final body = hasAuthor
        ? nodes
              .skip(1)
              .map((e) => e.origText ?? e.text ?? '')
              .join()
              .replaceFirst(RegExp(r'^\s*[:：]\s*'), '')
        : desc?.text ?? '';
    preview = VideoReplyPreview(
      id: commentId((json['rpid_str'] ?? json['rpid'])?.toString()),
      mid: hasAuthor ? commentId(first?.rid) : null,
      text: body,
    );
  }
}

class ModuleFold {
  List<String>? ids;
  String? statement;
  List<Owner>? users;

  ModuleFold.fromJson(Map<String, dynamic> json) {
    ids = (json['ids'] as List?)?.fromCast();
    statement = json['statement'] as String?;
    users = json.objects('users', Owner.fromJson);
  }
}

class ModuleCollection {
  String? count;
  int? id;
  String? name;
  String? title;

  ModuleCollection.fromJson(Map<String, dynamic> json) {
    count = json['count'] as String?;
    id = safeToInt(json['id']);
    name = json['name'] as String?;
    title = json['title'] as String?;
  }
}

class ModuleTop {
  ModuleTopDisplay? display;

  ModuleTop.fromJson(Map<String, dynamic> json) {
    display = json.object('display', ModuleTopDisplay.fromJson);
  }
}

class ModuleTopDisplay {
  ModuleTopAlbum? album;

  ModuleTopDisplay.fromJson(Map<String, dynamic> json) {
    album = json.object('album', ModuleTopAlbum.fromJson);
  }
}

class ModuleTopAlbum {
  List<Pic>? pics;

  ModuleTopAlbum.fromJson(Map<String, dynamic> json) {
    pics = json.objects('pics', Pic.fromJson);
  }
}

class ModuleBlocked {
  BgImg? bgImg;
  int? blockedType;
  Button? button;
  String? title;
  String? hintMessage;
  BgImg? icon;

  ModuleBlocked.fromJson(Map<String, dynamic> json) {
    bgImg = json.object('bg_img', BgImg.fromJson);
    blockedType = safeToInt(json['blocked_type']);
    button = json.object('button', Button.fromJson);
    title = json['title'] as String?;
    hintMessage = json['hint_message'] as String?;
    icon = json.object('icon', BgImg.fromJson);
  }
}

class Button {
  String? icon;
  String? jumpUrl;
  String? text;
  JumpStyle? jumpStyle;
  Check? check;

  Button.fromJson(Map<String, dynamic> json) {
    icon = json['icon'] as String?;
    jumpUrl = json['jump_url'] as String?;
    text = json['text'] as String?;
    jumpStyle = json.object('jump_style', JumpStyle.fromJson);
    check = json.object('check', Check.fromJson);
  }
}

class Check {
  String? text;

  Check.fromJson(Map<String, dynamic> json) {
    text = json['text'] as String?;
  }
}

class BgImg {
  String? imgDark;
  String? imgDay;

  BgImg.fromJson(Map<String, dynamic> json) {
    imgDark = json['img_dark'] as String?;
    imgDay = json['img_day'] as String?;
  }
}

class Basic {
  String? commentIdStr;
  int? commentType;
  String? ridStr;
  bool? isOnlyFans;

  ({int oid, int replyType})? get replyInfo {
    final id = int.tryParse(commentIdStr ?? '');
    final type = commentType;
    if (id == null || id <= 0 || type == null || type <= 0) return null;
    return (oid: id, replyType: type);
  }

  Basic.fromJson(Map<String, dynamic> json) {
    commentIdStr = json['comment_id_str'] as String?;
    commentType = safeToInt(json['comment_type']);
    ridStr = json['rid_str'] as String?;
    isOnlyFans = json['is_only_fans'] as bool? ?? json['isOnlyFans'] as bool?;
  }
}

// 单个动态详情 - 作者信息
class ModuleAuthorModel extends Avatar {
  String? pubAction;
  String? pubTime;
  int? pubTs;
  String? type;
  Decorate? decorate;
  bool? isTop;
  String? badgeText;

  ModuleAuthorModel.fromJson(Map<String, dynamic> json) : super.fromJson(json) {
    if (json['official'] != null) {
      officialVerify ??= BaseOfficialVerify.fromJson(
        json['official'] as Map<String, dynamic>,
      ); // opus
    }
    pubAction = json['pub_action'] as String?;
    pubTime = nonNullOrEmptyString(json['pub_time'] as String?);
    if (safeToInt(json['pub_ts']) case final pubTs? when pubTs > 0) {
      this.pubTs = pubTs;
    }
    type = json['type'] as String?;
    final decorate = json['decorate'] ?? json['decoration_card'];
    if (decorate is Map<String, dynamic>) {
      this.decorate = Decorate.fromJson(decorate);
    }
    isTop = json['is_top'] as bool?;
    badgeText = nonNullOrEmptyString(json['icon_badge']?['text'] as String?);
  }
}

class Decorate {
  String? cardUrl;
  Fan? fan;

  Decorate.fromJson(Map<String, dynamic> json)
    : cardUrl = json["card_url"] as String?,
      fan = json.object('fan', Fan.fromJson);
}

class Fan {
  String? color;
  String? numStr;

  Fan.fromJson(Map<String, dynamic> json)
    : color = json["color"] as String?,
      numStr = (json["num_str"] ?? json['num_desc']) as String?;
}

// 单个动态详情 - 动态信息
class ModuleDynamicModel {
  ModuleDynamicModel({
    this.additional,
    this.desc,
    this.major,
    this.topic,
  });

  DynamicAddModel? additional;
  DynamicDescModel? desc;
  DynamicMajorModel? major;
  DynamicTopicModel? topic;

  ModuleDynamicModel.fromJson(Map<String, dynamic> json) {
    additional = json.object('additional', DynamicAddModel.fromJson);
    desc = json.object('desc', DynamicDescModel.fromJson);
    if (json['major'] != null) {
      major = DynamicMajorModel.fromJson(json['major'] as Map<String, dynamic>);
    }
    topic = json.object('topic', DynamicTopicModel.fromJson);
  }
}

class DynamicAddModel {
  DynamicAddModel({
    this.type,
    this.vote,
    this.ugc,
    this.reserve,
    this.goods,
  });

  String? type;
  Vote? vote;
  Ugc? ugc;
  Reserve? reserve;
  Good? goods;
  UpowerLottery? upowerLottery;
  AddCommon? common;
  AddMatch? match;

  DynamicAddModel.fromJson(Map<String, dynamic> json) {
    type = json['type'] as String?;
    vote = json.object('vote', Vote.fromJson);
    ugc = json.object('ugc', Ugc.fromJson);
    reserve = json.object('reserve', Reserve.fromJson);
    goods = json.object('goods', Good.fromJson);
    upowerLottery = json.object('upower_lottery', UpowerLottery.fromJson);
    final common = json['common'];
    if (common != null && common['sub_type'] != 'game') {
      this.common = AddCommon.fromJson(common as Map<String, dynamic>);
    }
    match = json.object('match', AddMatch.fromJson);
  }
}

class AddMatch {
  Button? button;
  String? jumpUrl;
  MatchInfo? matchInfo;

  AddMatch.fromJson(Map<String, dynamic> json)
    : button = json.object('button', Button.fromJson),
      jumpUrl = json["jump_url"] as String?,
      matchInfo = json.object('match_info', MatchInfo.fromJson);
}

class MatchInfo {
  String? centerBottom;
  List<dynamic>? centerTop;
  TTeam? leftTeam;
  TTeam? rightTeam;
  String? subTitle;
  String? title;

  MatchInfo.fromJson(Map<String, dynamic> json)
    : centerBottom = json["center_bottom"] as String?,
      centerTop = json["center_top"] as List<dynamic>?,
      leftTeam = json.object('left_team', TTeam.fromJson),
      rightTeam = json.object('right_team', TTeam.fromJson),
      subTitle = json["sub_title"] as String?,
      title = json["title"] as String?;
}

class TTeam {
  String? name;
  String? pic;

  TTeam.fromJson(Map<String, dynamic> json)
    : name = json["name"] as String?,
      pic = json["pic"] as String?;
}

class AddCommon {
  Button? button;
  String? cover;
  String? desc1;
  String? desc2;
  String? jumpUrl;
  String? title;

  AddCommon.fromJson(Map<String, dynamic> json)
    : button = json.object('button', Button.fromJson),
      cover = json["cover"] as String?,
      desc1 = json["desc1"] as String?,
      desc2 = json["desc2"] as String?,
      jumpUrl = json["jump_url"] as String?,
      title = json["title"] as String?;
}

class UpowerLottery {
  Button? button;
  Desc? desc;
  Hint? hint;
  String? jumpUrl;
  String? title;

  UpowerLottery.fromJson(Map<String, dynamic> json)
    : button = json.object('button', Button.fromJson),
      desc = json.object('desc', Desc.fromJson),
      hint = json.object('hint', Hint.fromJson),
      jumpUrl = json["jump_url"] as String?,
      title = json["title"] as String?;
}

class Hint {
  String? text;

  Hint.fromJson(Map<String, dynamic> json) : text = json["text"] as String?;
}

class JumpStyle {
  String? text;

  JumpStyle.fromJson(Map<String, dynamic> json)
    : text = json["text"] as String?;
}

class Vote {
  Vote({
    this.joinNum,
    this.voteId,
    this.title,
  });

  int? joinNum;
  int? voteId;
  String? title;

  Vote.fromJson(Map<String, dynamic> json) {
    joinNum = safeToInt(json['join_num']);
    voteId = safeToInt(json['vote_id']);
    title =
        nonNullOrEmptyString(json['title'] as String?) ??
        nonNullOrEmptyString(json['desc'] as String?);
  }
}

class Ugc {
  Ugc({
    this.cover,
    this.descSecond,
    this.jumpUrl,
    this.title,
  });

  String? cover;
  String? descSecond;
  String? jumpUrl;
  String? title;

  Ugc.fromJson(Map<String, dynamic> json) {
    cover = json['cover'] as String?;
    descSecond = json['desc_second'] as String?;
    jumpUrl = json['jump_url'] as String?;
    title = json['title'] as String?;
  }
}

class Reserve {
  Reserve({
    this.button,
    this.desc1,
    this.desc2,
    this.desc3,
    this.reserveTotal,
    this.rid,
    this.state,
    this.title,
  });

  ReserveBtn? button;
  Desc? desc1;
  Desc? desc2;
  Desc? desc3;
  int? reserveTotal;
  int? rid;
  int? state;
  String? title;

  Reserve.fromJson(Map<String, dynamic> json) {
    button = json.object('button', ReserveBtn.fromJson);
    desc1 = json.object('desc1', Desc.fromJson);
    desc2 = json.object('desc2', Desc.fromJson);
    desc3 = json.object('desc3', Desc.fromJson);
    reserveTotal = safeToInt(json['reserve_total']);
    rid = safeToInt(json['rid']);
    state = safeToInt(json['state']);
    title = json['title'] as String?;
  }
}

class ReserveBtn {
  ReserveBtn({
    this.status,
    this.type,
    this.checkText,
    this.uncheckText,
  });

  int? status;
  int? type;
  String? checkText;
  String? uncheckText;
  int? disable;
  String? jumpText;
  String? jumpUrl;

  ReserveBtn.fromJson(Map<String, dynamic> json) {
    status = safeToInt(json['status']);
    type = safeToInt(json['type']);
    checkText = json['check']?['text'] as String? ?? '已预约';
    uncheckText = json['uncheck']?['text'] as String? ?? '预约';
    disable = safeToInt(json['uncheck']?['disable']);
    jumpText = json['jump_style']?['text'] as String?;
    jumpUrl = json['jump_url'] as String?;
  }
}

class Desc {
  Desc({
    this.text,
    this.jumpUrl,
  });

  String? text;
  String? jumpUrl;

  Desc.fromJson(Map<String, dynamic> json) {
    text = json['text'] as String?;
    jumpUrl = json["jump_url"] as String?;
  }
}

class Good {
  Good({
    this.items,
  });

  List<GoodItem>? items;

  Good.fromJson(Map<String, dynamic> json) {
    items = json.objects('items', GoodItem.fromJson);
  }
}

class GoodItem {
  GoodItem({
    this.cover,
    this.jumpDesc,
    this.jumpUrl,
    this.name,
    this.price,
  });

  String? cover;
  String? jumpDesc;
  String? jumpUrl;
  String? name;
  String? price;

  GoodItem.fromJson(Map<String, dynamic> json) {
    cover = json['cover'] as String?;
    jumpDesc = json['jump_desc'] as String?;
    jumpUrl = json['jump_url'] as String?;
    name = json['name'] as String?;
    price = json['price'] as String?;
  }
}

class DynamicDescModel {
  DynamicDescModel({
    this.richTextNodes,
    this.text,
  });

  List<RichTextNodeItem>? richTextNodes;
  String? text;

  DynamicDescModel.fromJson(Map<String, dynamic> json) {
    richTextNodes = json.objects('rich_text_nodes', RichTextNodeItem.fromJson);
    text = json['text'] as String?;
  }
}

class DynamicMajorModel {
  DynamicMajorModel({
    this.archive,
    this.ugcSeason,
    this.opus,
    this.pgc,
    this.liveRcmd,
    this.live,
    this.none,
    this.type,
    this.courses,
    this.common,
    this.music,
    this.blocked,
    this.medialist,
  });

  DynamicArchiveModel? archive;
  DynamicArchiveModel? ugcSeason;
  DynamicOpusModel? opus;
  DynamicArchiveModel? pgc;
  LivePlayInfo? liveRcmd;
  DynamicLive2Model? live;
  DynamicNoneModel? none;
  String? type;
  DynamicArchiveModel? courses;
  Common? common;
  Common? upowerCommon;
  Music? music;
  ModuleBlocked? blocked;
  Medialist? medialist;

  LivePlayInfo? liveSubscription;

  DynamicMajorModel.fromJson(Map<String, dynamic> json) {
    archive = json.object('archive', DynamicArchiveModel.fromJson);
    ugcSeason = json.object('ugc_season', DynamicArchiveModel.fromJson);
    opus = json.object('opus', DynamicOpusModel.fromJson);
    pgc = json.object('pgc', DynamicArchiveModel.fromJson);
    liveRcmd = LivePlayInfo.fromCard(json['live_rcmd']);
    live = json.object('live', DynamicLive2Model.fromJson);
    none = json.object('none', DynamicNoneModel.fromJson);
    type = json['type'] as String?;
    courses = json.object('courses', DynamicArchiveModel.fromJson);
    common = json.object('common', Common.fromJson);
    upowerCommon = json.object('upower_common', Common.fromJson);
    music = json.object('music', Music.fromJson);
    blocked = json.object('blocked', ModuleBlocked.fromJson);
    medialist = json.object('medialist', Medialist.fromJson);
    if (json['subscription_new'] case final Map<String, dynamic> subscription) {
      liveSubscription = LivePlayInfo.fromCard(subscription['live_rcmd']);
    }
  }
}

class Music {
  int? id;
  String? cover;
  String? title;
  String? label;

  Music.fromJson(Map<String, dynamic> json) {
    id = safeToInt(json['id']);
    cover = json['cover'] as String?;
    title = json['title'] as String?;
    label = json['label'] as String?;
  }
}

class Medialist {
  dynamic id;
  String? cover;
  String? title;
  String? subTitle;
  String? jumpUrl;
  Badge? badge;

  Medialist.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    cover = json['cover'] as String?;
    title = json['title'] as String?;
    subTitle = json['sub_title'] as String?;
    jumpUrl = json['jump_url'] as String?;
    badge = json.object('badge', Badge.fromJson);
  }
}

class LivePlayInfo {
  // Both card types carry the same serialized live_play_info. A stale
  // broadcast may be absent without invalidating the rest of the feed.
  static LivePlayInfo? fromCard(Object? card) {
    if (card is! Map || card['content'] is! String) return null;
    try {
      final content = jsonDecode(card['content'] as String);
      if (content case {'live_play_info': final Map<String, dynamic> info}) {
        return LivePlayInfo.fromJson(info);
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  int? roomId;
  int? liveStatus;
  String? title;
  String? cover;
  String? areaName;
  WatchedShow? watchedShow;

  LivePlayInfo.fromJson(Map<String, dynamic> json)
    : roomId = safeToInt(json["room_id"]),
      liveStatus = safeToInt(json["live_status"]),
      title = json["title"] as String?,
      cover = json["cover"] as String?,
      areaName = json["area_name"] as String?,
      watchedShow = json.object('watched_show', WatchedShow.fromJson);
}

class DynamicTopicModel {
  DynamicTopicModel({
    this.id,
    this.name,
  });

  int? id;
  String? name;

  DynamicTopicModel.fromJson(Map<String, dynamic> json) {
    id = safeToInt(json['id']);
    name = json['name'] as String?;
  }
}

class DynamicArchiveModel {
  DynamicArchiveModel({
    this.id,
    this.aid,
    this.badge,
    this.bvid,
    this.cover,
    this.durationText,
    this.jumpUrl,
    this.stat,
    this.title,
    this.type,
    this.epid,
    this.seasonId,
  });

  int? id;
  int? aid;
  Badge? badge;
  String? bvid;
  String? cover;
  String? durationText;
  String? jumpUrl;
  Stat? stat;
  String? title;
  int? type;
  int? epid;
  int? seasonId;

  DynamicArchiveModel.fromJson(Map<String, dynamic> json) {
    id = safeToInt(json['id']);
    aid = safeToInt(json['aid']);
    badge = json.object('badge', Badge.fromJson);
    bvid = json['bvid'] as String? ?? json['epid'].toString();
    cover = json['cover'] as String?;
    durationText = json['duration_text'] as String?;
    jumpUrl = json['jump_url'] as String?;
    stat = json.object('stat', Stat.fromJson);
    title = json['title'] as String?;
    type = safeToInt(json['type']);
    epid = safeToInt(json['epid']);
    seasonId = safeToInt(json['season_id']);
  }
}

class Badge {
  Badge({
    this.text,
  });

  String? text;

  Badge.fromJson(Map<String, dynamic> json) {
    text = json['text'] == '投稿视频' ? null : json['text'] as String?;
  }
}

class DynamicOpusModel {
  DynamicOpusModel({
    this.pics,
    this.summary,
    this.title,
  });

  List<OpusPicModel>? pics;
  SummaryModel? summary;
  String? title;
  bool? redirect;

  static const redirectText = '全文';

  DynamicOpusModel.fromJson(Map<String, dynamic> json) {
    pics = json.objects('pics', OpusPicModel.fromJson);
    summary = json.object('summary', SummaryModel.fromJson);
    title = json['title'] as String?;
    if (json['fold_action'] case final List<dynamic> list
        when list.length == 1) {
      if (list.first == redirectText) {
        redirect = true;
      }
    }
  }
}

class SummaryModel {
  SummaryModel({
    this.richTextNodes,
    this.text,
  });

  List<RichTextNodeItem>? richTextNodes;
  String? text;

  SummaryModel.fromJson(Map<String, dynamic> json) {
    richTextNodes = json.objects('rich_text_nodes', RichTextNodeItem.fromJson);
    text = json['text'] as String?;
  }
}

class RichTextNodeItem {
  RichTextNodeItem({
    this.emoji,
    this.origText,
    this.text,
    this.type,
    this.rid,
  });

  Emoji? emoji;
  String? origText;
  String? text;
  String? type;
  String? rid;
  List<OpusPicModel>? pics;
  List<OpusPicModel>? dynPic;
  String? jumpUrl;

  RichTextNodeItem.fromJson(Map<String, dynamic> json) {
    emoji = json.object('emoji', Emoji.fromJson);
    origText = json['orig_text'] as String?;
    text = json['text'] as String?;
    type = json['type'] as String?;
    rid = json['rid'] as String?;
    pics = json.objects('pics', OpusPicModel.fromJson);
    jumpUrl = json['jump_url'] as String?;
  }
}

class DynamicNoneModel {
  DynamicNoneModel({
    this.tips,
  });

  String? tips;

  DynamicNoneModel.fromJson(Map<String, dynamic> json) {
    tips = json['tips'] as String?;
  }
}

sealed class PicModel {}

class FilePicModel extends PicModel {
  final String path;
  final bool temporary;

  FilePicModel({
    required this.path,
    this.temporary = false,
  });
}

class OpusPicModel extends PicModel {
  OpusPicModel({
    this.width,
    this.height,
    this.src,
    this.url,
    this.size,
  });

  int? width;
  int? height;
  String? src;
  String? url;
  String? liveUrl;
  num? size;

  OpusPicModel.fromJson(Map<String, dynamic> json) {
    width = safeToInt(json['width']);
    height = safeToInt(json['height']);
    src = json['src'] as String?;
    url = json['url'] as String?;
    liveUrl = json['live_url'] as String?;
    size = json['size'] as num?;
  }

  Map<String, dynamic> toJson() => {
    'img_width': width,
    'img_height': height,
    'img_size': size,
    'img_src': url,
  };
}

class DynamicLive2Model {
  DynamicLive2Model({
    this.badge,
    this.cover,
    this.descFirst,
    this.id,
    this.liveState,
    this.title,
  });

  Badge? badge;
  String? cover;
  String? descFirst;
  int? id;
  int? liveState;
  String? title;

  DynamicLive2Model.fromJson(Map<String, dynamic> json) {
    badge = json.object('badge', Badge.fromJson);
    cover = json['cover'] as String?;
    descFirst = json['desc_first'] as String?;
    id = safeToInt(json['id']);
    liveState = safeToInt(json['live_state']);
    title = json['title'] as String?;
  }
}

class ModuleTag {
  ModuleTag({
    this.text,
  });

  String? text;

  ModuleTag.fromJson(Map<String, dynamic> json) {
    text = nonNullOrEmptyString(json['text'] as String?);
  }
}

// 动态状态 转发、评论、点赞
class ModuleStatModel {
  ModuleStatModel({
    this.comment,
    this.forward,
    this.like,
    this.favorite,
  });

  DynamicStat? comment;
  DynamicStat? forward;
  DynamicStat? like;
  DynamicStat? favorite;

  ModuleStatModel.fromJson(Map<String, dynamic> json) {
    comment = json.object('comment', DynamicStat.fromJson);
    forward = json.object('forward', DynamicStat.fromJson);
    like = json.object('like', DynamicStat.fromJson);
    if (json['favorite'] != null) {
      favorite = DynamicStat.fromJson(json['favorite'] as Map<String, dynamic>);
    }
  }
}

// 动态状态
class DynamicStat {
  DynamicStat({
    this.count,
    this.status,
  });

  int? count;
  bool? status;

  DynamicStat.fromJson(Map<String, dynamic> json) {
    if (safeToInt(json['count']) case final count? when count >= 0) {
      this.count = count;
    }
    status = safeToBool(json['status'], () => 'STATE_LIKE');
  }
}

class Stat {
  Stat({
    this.danmu,
    this.play,
  });

  String? danmu;
  String? play;

  Stat.fromJson(Map<String, dynamic> json) {
    danmu = json['danmaku'] as String?;
    play = json['play'] as String?;
  }
}
