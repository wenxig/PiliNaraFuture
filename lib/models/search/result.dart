import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/domain/user_visibility.dart';
import 'package:pilinarafuture/models/horizontal_video_model.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models/model_video.dart';
import 'package:pilinarafuture/models/search/search_esports.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/em.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

abstract class SearchNumData<T> {
  SearchNumData({
    this.numResults,
    this.list,
  });

  int? numResults;
  List<T>? list;

  // A nonempty server page can become empty in the decoder and again
  // under the user's local recommendation rules.
  int? _sourceCount;
  bool get hasSourceRows => (_sourceCount ?? list?.length ?? 0) > 0;

  void _readPage(
    List<dynamic>? source,
    UserVisibility visibility,
    T Function(Map<String, dynamic>) decode, {
    String field = 'mid',
  }) {
    _sourceCount = source?.length ?? 0;
    list = source == null
        ? null
        : [
            for (final item in source)
              if (visibility.accepts(safeToInt(item[field])))
                decode(item as Map<String, dynamic>),
          ];
  }
}

class SearchVideoData extends SearchNumData<SearchVideoItemModel> {
  SearchVideoData({
    super.numResults,
    super.list,
  });

  SearchVideoData.fromJson(
    Map<String, dynamic> json, {
    required UserVisibility visibility,
  }) {
    numResults = (json['numResults'] as num?)?.toInt();
    _readPage(
      json['result'] as List?,
      visibility,
      SearchVideoItemModel.fromJson,
    );
  }

  List<SearchUser>? searchUser;
  List<SearchPgcItemModel>? searchMedia;
  List<SearchActivity>? searchActivity;
  SearchEsports? searchEsports;

  SearchVideoData.fromSearchAll(
    Map<String, dynamic> json, {
    required UserVisibility visibility,
    required String liveOrigin,
  }) {
    numResults = (json['numResults'] as num?)?.toInt();
    if (json['result'] case List<dynamic> result when result.isNotEmpty) {
      for (final item in result) {
        switch (item['result_type']) {
          case 'video':
            _readPage(
              item['data'] as List?,
              visibility,
              SearchVideoItemModel.fromJson,
            );
          case 'bili_user':
            if (item['data'] case List<dynamic> users when users.isNotEmpty) {
              for (final e in users) {
                if (!visibility.blocked.contains(safeToInt(e['mid']))) {
                  (searchUser ??= <SearchUser>[]).add(
                    SearchUser.fromJson(e as Map<String, dynamic>),
                  );
                }
              }
            }
          case 'media_bangumi' || 'media_ft':
            if (item['data'] case List<dynamic> medias when medias.isNotEmpty) {
              (searchMedia ??= <SearchPgcItemModel>[]).addAll(
                medias.map(
                  (e) => SearchPgcItemModel.fromJson(e as Map<String, dynamic>),
                ),
              );
            }
          case 'activity':
            if (item['data'] case List<dynamic> activities
                when activities.isNotEmpty) {
              for (final e in activities) {
                if (e['url'] case final String url
                    when url == liveOrigin ||
                        url.startsWith('$liveOrigin/') ||
                        url.startsWith('$liveOrigin?') ||
                        url.startsWith('$liveOrigin#')) {
                  final model = SearchActivity.fromJson(
                    e as Map<String, dynamic>,
                    url,
                  );
                  (searchActivity ??= <SearchActivity>[]).add(model);
                }
              }
            }
          case 'esports':
            if (item['data'] case List<dynamic> esports
                when esports.isNotEmpty) {
              try {
                searchEsports = SearchEsports.fromJson(
                  esports.first as Map<String, dynamic>,
                );
              } catch (_) {
                if (kDebugMode) rethrow;
              }
            }
        }
      }
    }
  }
}

class SearchActivity {
  int? id;
  String? title;
  String? desc;
  String? cover;
  String url;
  int? state;
  int? status;
  String? author;

  SearchActivity({
    this.id,
    this.title,
    this.desc,
    this.cover,
    required this.url,
    this.state,
    this.status,
    this.author,
  });

  factory SearchActivity.fromJson(Map<String, dynamic> json, String url) {
    return SearchActivity(
      id: json['id'] as int?,
      title: json['title'] as String?,
      desc: json['desc'] as String?,
      cover: json['cover'] as String?,
      url: url,
      state: json['state'] as int?,
      status: json['status'] as int?,
      author: json['author'] as String?,
    );
  }
}

class SearchUser {
  int? mid;
  String? uname;
  String? usign;
  int? fans;
  int? videos;
  String? upic;
  String? verifyInfo;
  int? level;
  int? gender;
  int? isUpuser;
  int? isLive;
  int? roomId;
  List<SearchVideoItemModel>? res;
  BaseOfficialVerify? officialVerify;
  int? isSeniorMember;

  SearchUser({
    this.mid,
    this.uname,
    this.usign,
    this.fans,
    this.videos,
    this.upic,
    this.verifyInfo,
    this.level,
    this.gender,
    this.isUpuser,
    this.isLive,
    this.roomId,
    this.res,
    this.officialVerify,
    this.isSeniorMember,
  });

  factory SearchUser.fromJson(Map<String, dynamic> json) => SearchUser(
    mid: safeToInt(json['mid']),
    uname: json['uname'] as String?,
    usign: json['usign'] as String?,
    fans: json['fans'] as int?,
    videos: json['videos'] as int?,
    upic: json['upic'] as String?,
    verifyInfo: json['verify_info'] as String?,
    level: json['level'] as int?,
    gender: json['gender'] as int?,
    isUpuser: json['is_upuser'] as int?,
    isLive: json['is_live'] as int?,
    roomId: json['room_id'] as int?,
    res: json.objects('res', SearchVideoItemModel.fromJson),
    officialVerify: json.object('official_verify', BaseOfficialVerify.fromJson),
    isSeniorMember: json['is_senior_member'] as int?,
  );
}

class SearchVideoItemModel extends HorizontalVideoModel {
  int? id;
  String? arcurl;
  String? _tag;
  List<String>? _tags;
  String? get tag => _tag;
  set tag(String? value) {
    if (value == _tag) return;
    _tag = value;
    _tags = null;
  }

  /// Parse on the first tag query only, not for every keyword edit.
  List<String> get tags => _tags ??= _tag == null || _tag!.isEmpty
      ? const []
      : List.unmodifiable(
          _tag!
              .split(',')
              .map((part) => part.trim())
              .where((part) => part.isNotEmpty),
        );
  int? ctime;

  @override
  int? get seasonId => aid;

  SearchVideoItemModel.fromJson(Map<String, dynamic> json) {
    id = json['id'] as int?;
    arcurl = json['arcurl'] as String?;
    tag = json['tag'] as String?;
    aid = json['aid'] as int?;
    bvid = json['bvid'] as String?;
    titleList = Em.regTitle(json['title'] as String);
    title = titleList!.map((i) => i.text).join();
    desc = json['description'] as String?;
    cover = json['pic'] as String?;
    pubdate = json['pubdate'] as int?;
    ctime = json['senddate'] as int?;
    duration = DurationUtils.parseDuration(json['duration'] as String?);
    owner = SearchOwner.fromJson(json);
    stat = SearchStat.fromJson(json);
    switch (json['type']) {
      case 'ketang':
        badge = '课堂';
        isPugv = true;
      case 'live_room':
        badge = '直播';
        isLive = true;
        roomId = json['roomid'] as int?;
      default:
        if (json['is_union_video'] == 1) {
          badge = '合作';
        }
    }
  }
}

class SearchStat extends BaseStat {
  // 收藏数
  int? favorite;
  // 评论数
  int? reply;

  SearchStat.fromJson(Map<String, dynamic> json) {
    view = safeToInt(json['play']);
    danmu = safeToInt(json['danmaku']);
    favorite = safeToInt(json['favorite']);
    reply = safeToInt(json['review']);
    like = safeToInt(json['like']);
  }
}

class SearchOwner extends Owner {
  SearchOwner.fromJson(Map<String, dynamic> json) {
    mid = safeToInt(json['mid']);
    name = json["author"] as String?;
    face = json['upic'] as String?;
  }
}

class SearchUserData extends SearchNumData<SearchUserItemModel> {
  SearchUserData({
    super.numResults,
    super.list,
  });

  SearchUserData.fromJson(
    Map<String, dynamic> json, {
    required UserVisibility visibility,
  }) {
    numResults = (json['numResults'] as num?)?.toInt();
    _readPage(
      json['result'] as List?,
      visibility,
      SearchUserItemModel.fromJson,
    );
  }
}

class SearchUserItemModel {
  SearchUserItemModel({
    this.type,
    this.mid,
    this.uname,
    this.usign,
    this.fans,
    this.videos,
    this.upic,
    this.faceNft,
    this.faceNftType,
    this.verifyInfo,
    this.level,
    this.gender,
    this.isUpUser,
    this.isLive,
    this.roomId,
    this.officialVerify,
    this.isSeniorMember,
  });

  String? type;
  int? mid;
  String? uname;
  String? usign;
  int? fans;
  int? videos;
  String? upic;
  int? faceNft;
  int? faceNftType;
  String? verifyInfo;
  int? level;
  int? gender;
  int? isUpUser;
  int? isLive;
  int? roomId;
  BaseOfficialVerify? officialVerify;
  int? isSeniorMember;

  SearchUserItemModel.fromJson(Map<String, dynamic> json) {
    type = json['type'] as String?;
    mid = safeToInt(json['mid']);
    uname = json['uname'] as String?;
    usign = json['usign'] as String?;
    fans = json['fans'] as int?;
    videos = json['videos'] as int?;
    upic = json['upic'] as String?;
    faceNft = json['face_nft'] as int?;
    faceNftType = json['face_nft_type'] as int?;
    verifyInfo = json['verify_info'] as String?;
    level = json['level'] as int?;
    gender = json['gender'] as int?;
    isUpUser = json['is_upuser'] as int?;
    isLive = json['is_live'] as int?;
    roomId = json['room_id'] as int?;
    officialVerify = json.object(
      'official_verify',
      BaseOfficialVerify.fromJson,
    );
    isSeniorMember = json['is_senior_member'] as int?;
  }
}

class SearchLiveData extends SearchNumData<SearchLiveItemModel> {
  SearchLiveData({
    super.numResults,
    super.list,
  });

  SearchLiveData.fromJson(
    Map<String, dynamic> json, {
    required UserVisibility visibility,
  }) {
    numResults = (json['numResults'] as num?)?.toInt();
    _readPage(
      json['result'] as List?,
      visibility,
      SearchLiveItemModel.fromJson,
      field: 'uid',
    );
  }
}

class SearchLiveItemModel {
  SearchLiveItemModel({
    this.rankOffset,
    this.uid,
    this.tags,
    this.liveTime,
    this.uname,
    this.uface,
    this.face,
    this.userCover,
    this.type,
    required this.title,
    this.cover,
    this.pic,
    this.online,
    this.rankIndex,
    this.rankScore,
    this.roomid,
    this.attentions,
    this.cateName,
  });

  int? rankOffset;
  int? uid;
  String? tags;
  String? liveTime;
  String? uname;
  String? uface;
  String? face;
  String? userCover;
  String? type;
  late List<({bool isEm, String text})> title;
  String? cover;
  String? pic;
  int? online;
  int? rankIndex;
  int? rankScore;
  int? roomid;
  int? attentions;
  String? cateName;
  Map<String, dynamic>? watchedShow;

  SearchLiveItemModel.fromJson(Map<String, dynamic> json) {
    rankOffset = json['rank_offset'] as int?;
    uid = safeToInt(json['uid']);
    tags = json['tags'] as String?;
    liveTime = json['live_time'] as String?;
    uname = json['uname'] as String?;
    uface = json['uface'] as String?;
    face = json['uface'] as String?;
    userCover = json['user_cover'] as String?;
    type = json['type'] as String?;
    title = Em.regTitle(json['title'] as String);
    cover = json['cover'] as String?;
    pic = json['cover'] as String?;
    online = json['online'] as int?;
    rankIndex = json['rank_index'] as int?;
    rankScore = json['rank_score'] as int?;
    roomid = json['roomid'] as int?;
    attentions = json['attentions'] as int?;
    if (json['cate_name'] case String name) cateName = Em.regCate(name);
  }
}

class SearchPgcData extends SearchNumData<SearchPgcItemModel> {
  SearchPgcData({
    super.numResults,
    super.list,
  });

  SearchPgcData.fromJson(Map<String, dynamic> json) {
    numResults = (json['numResults'] as num?)?.toInt();
    list = json.objects('result', SearchPgcItemModel.fromJson);
  }
}

class SearchPgcItemModel {
  SearchPgcItemModel({
    this.type,
    this.mediaId,
    required this.title,
    this.orgTitle,
    this.mediaType,
    this.cv,
    this.staff,
    this.seasonId,
    this.isAvid,
    this.hitEpids,
    this.seasonType,
    this.seasonTypeName,
    this.url,
    this.buttonText,
    this.isFollow,
    this.isSelection,
    this.cover,
    this.areas,
    this.styles,
    this.gotoUrl,
    this.desc,
    this.pubtime,
    this.mediaMode,
    this.mediaScore,
    this.indexShow,
  });

  String? type;
  int? mediaId;
  late List<({bool isEm, String text})> title;
  String? orgTitle;
  int? mediaType;
  String? cv;
  String? staff;
  int? seasonId;
  bool? isAvid;
  String? hitEpids;
  int? seasonType;
  String? seasonTypeName;
  String? url;
  String? buttonText;
  int? isFollow;
  int? isSelection;
  String? cover;
  String? areas;
  String? styles;
  String? gotoUrl;
  String? desc;
  int? pubtime;
  int? mediaMode;
  Map<String, dynamic>? mediaScore;
  String? indexShow;

  SearchPgcItemModel.fromJson(Map<String, dynamic> json) {
    type = json['type'] as String?;
    mediaId = json['media_id'] as int?;
    title = Em.regTitle(json['title'] as String);
    orgTitle = json['org_title'] as String?;
    mediaType = json['media_type'] as int?;
    cv = json['cv'] as String?;
    staff = json['staff'] as String?;
    seasonId = json['season_id'] as int?;
    isAvid = json['is_avid'] as bool?;
    hitEpids = json['hit_epids'] as String?;
    seasonType = json['season_type'] as int?;
    seasonTypeName = json['season_type_name'] as String?;
    url = json['url'] as String?;
    buttonText = json['button_text'] as String?;
    isFollow = json['is_follow'] as int?;
    isSelection = json['is_selection'] as int?;
    cover = json['cover'] as String?;
    areas = json['areas'] as String?;
    styles = json['styles'] as String?;
    gotoUrl = json['goto_url'] as String?;
    desc = json['desc'] as String?;
    pubtime = json['pubtime'] as int?;
    mediaMode = json['media_mode'] as int?;
    mediaScore = json['media_score'] as Map<String, dynamic>?;
    indexShow = json['index_show'] as String?;
  }
}

class SearchArticleData extends SearchNumData<SearchArticleItemModel> {
  SearchArticleData({
    super.numResults,
    super.list,
  });

  SearchArticleData.fromJson(
    Map<String, dynamic> json, {
    required UserVisibility visibility,
  }) {
    numResults = (json['numResults'] as num?)?.toInt();
    _readPage(
      json['result'] as List?,
      visibility,
      SearchArticleItemModel.fromJson,
    );
  }
}

class SearchArticleItemModel {
  SearchArticleItemModel({
    this.pubTime,
    this.like,
    required this.title,
    this.subTitle,
    this.rankOffset,
    this.mid,
    this.imageUrls,
    this.id,
    this.categoryId,
    this.view,
    this.reply,
    this.desc,
    this.rankScore,
    this.type,
    this.templateId,
    this.categoryName,
  });

  int? pubTime;
  int? like;
  late List<({bool isEm, String text})> title;
  String? subTitle;
  int? rankOffset;
  int? mid;
  List<String>? imageUrls;
  int? id;
  int? categoryId;
  int? view;
  int? reply;
  String? desc;
  int? rankScore;
  String? type;
  int? templateId;
  String? categoryName;

  SearchArticleItemModel.fromJson(Map<String, dynamic> json) {
    pubTime = json['pub_time'] as int?;
    like = json['like'] as int?;
    title = Em.regTitle(json['title'] as String);
    subTitle = title.map((e) => e.text).join();
    rankOffset = json['rank_offset'] as int?;
    mid = safeToInt(json['mid']);
    imageUrls = (json['image_urls'] as List?)?.fromCast();
    id = json['id'] as int?;
    categoryId = json['category_id'] as int?;
    view = json['view'] as int?;
    reply = json['reply'] as int?;
    desc = json['desc'] as String?;
    rankScore = json['rank_score'] as int?;
    type = json['type'] as String?;
    templateId = json['templateId'] as int?;
    categoryName = json['category_name'] as String?;
  }
}
