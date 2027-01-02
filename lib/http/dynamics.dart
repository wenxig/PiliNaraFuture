import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_pages.dart';
import 'package:pilinarafuture/features/dynamics/data/preferences.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/error_msg.dart';
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamics_type.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models/dynamics/up.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/models_new/article/article_info/data.dart';
import 'package:pilinarafuture/models_new/article/article_list/data.dart';
import 'package:pilinarafuture/models_new/article/article_view/data.dart';
import 'package:pilinarafuture/models_new/bubble/data.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/data.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/group.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_reaction/data.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_reserve/data.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_reserve_info/data.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/topic_card_list.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/top_details.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/topic_item.dart';
import 'package:pilinarafuture/models_new/followee_votes/vote.dart';
import 'package:pilinarafuture/utils/wbi_sign.dart';

abstract final class DynamicsHttp {
  // 用户动态
  @pragma('vm:notify-debugger-on-exception')
  static Future<LoadingState<DynamicsDataModel>> memberDynamic({
    String? offset,
    required int mid,
  }) {
    final visibility = dynamicPreferences.snapshot();
    return loadDynamicPages(offset, (offset) async {
      String dmImgStr = ClientIds.imageParameter(16, 64);
      String dmCoverImgStr = ClientIds.imageParameter(32, 128);
      final params = await WbiSign.makSign({
        'offset': offset ?? '',
        'host_mid': mid,
        'timezone_offset': '-480',
        'features': Constants.dynFeatures,
        'platform': 'web',
        'web_location': '333.1387',
        'dm_img_list': '[]',
        'dm_img_str': dmImgStr,
        'dm_cover_img_str': dmCoverImgStr,
        'dm_img_inter': '{"ds":[],"wh":[0,0,0],"of":[0,0,0]}',
        'x-bili-device-req-json':
            '{"platform":"web","device":"pc","spmid":"333.1387"}',
      });
      final res = await biliHttp.get(
        Api.memberDynamic,
        queryParameters: params,
        options: Options(
          headers: {
            'user-agent': BrowserUa.pc,
            'origin': 'https://space.bilibili.com',
            'referer': 'https://space.bilibili.com/$mid/dynamic',
          },
        ),
      );
      return res.mapEnvelope(
        (body) => DynamicsDataModel.fromJson(
          body['data'] as Map<String, dynamic>,
          include: visibility.allows,
        ),
        messages: errorMsg,
      );
    });
  }

  static Future<LoadingState<DynamicsDataModel>> dynSearch({
    required int pn,
    required dynamic mid,
    required dynamic offset,
    required String keyword,
  }) async {
    final res = await biliHttp.get(
      Api.dynSearch,
      queryParameters: {
        'host_mid': mid,
        'page': pn,
        'offset': offset,
        'keyword': keyword,
        'features': Constants.dynFeatures,
        'web_location': 333.1387,
      },
    );
    return res.mapEnvelope(
      (body) => DynamicsDataModel.fromJson(
        body['data'] as Map<String, dynamic>,
        include: dynamicPreferences.snapshot().allows,
      ),
    );
  }

  @pragma('vm:notify-debugger-on-exception')
  static Future<LoadingState<DynamicsDataModel>> followDynamic({
    int? hostMid,
    String? offset,
    Set<int>? tempBannedList,
    DynamicsTabType type = .all,
  }) {
    final visibility = dynamicPreferences.snapshot(
      authorChannel: type == .up,
      temporary: tempBannedList,
    );
    return loadDynamicPages(offset, (offset) async {
      Map<String, dynamic> data = {
        if (type == .up) 'host_mid': hostMid else 'type': type.name,
        'offset': ?offset,
        'features': Constants.dynFeatures,
      };
      final res = await biliHttp.get(Api.followDynamic, queryParameters: data);
      return res.mapEnvelope(
        (body) => DynamicsDataModel.fromJson(
          body['data'] as Map<String, dynamic>,
          include: visibility.allows,
        ),
        messages: const {4101132: '没有数据'},
      );
    });
  }

  static Future<LoadingState<FollowUpModel>> followUp() async {
    final res = await biliHttp.get(
      Api.followUp,
      queryParameters: {
        'up_list_more': 1,
        'web_location': 333.1365,
      },
    );
    return res.payload(FollowUpModel.fromJson);
  }

  static Future<LoadingState<FollowUpModel>> dynUpList(String? offset) async {
    final res = await biliHttp.get(
      Api.dynUplist,
      queryParameters: {
        'offset': ?offset,
        'platform': 'web',
        'web_location': 333.1365,
      },
    );
    return res.payload(FollowUpModel.fromUpList);
  }

  static Future<LoadingState<FollowUpModel>> followings({
    int? vmid,
    int? pn,
    int ps = 20,
    String orderType = '', // ''=>最近关注，'attention'=>最常访问
  }) async {
    final res = await biliHttp.get(
      Api.followings,
      queryParameters: {
        'vmid': vmid,
        'pn': pn,
        'ps': ps,
        'order': 'desc',
        'order_type': orderType,
      },
    );
    return res.payload(FollowUpModel.fromFollowList, messages: errorMsg);
  }

  // 动态点赞
  static Future<LoadingState<void>> thumbDynamic({
    required String? dynamicId,
    required int? up,
  }) async {
    final actor = activeAccounts.main;
    final res = await biliHttp.post(
      Api.thumbDynamic,
      queryParameters: {
        'csrf': actor.csrf,
      },
      data: {
        'dyn_id_str': dynamicId,
        'up': up,
        'spmid': '333.1365.0.0',
      },
      options: Options(
        extra: {'account': actor},
        headers: {
          'referer': HttpString.dynamicShareBaseUrl,
        },
      ),
    );
    return res.acknowledge();
  }

  @pragma('vm:notify-debugger-on-exception')
  static Future<LoadingState<DynamicItemModel>> dynamicDetail({
    dynamic id,
    dynamic rid,
    dynamic type,
    bool clearCookie = false,
  }) async {
    final res = await biliHttp.get(
      Api.dynamicDetail,
      queryParameters: {
        'timezone_offset': -480,
        'id': ?id,
        'rid': ?rid,
        'type': ?type,
        'features': Constants.dynDetailFeatures,
        'gaia_source': 'Athena',
        'web_location': '333.1330',
        'x-bili-device-req-json':
            '{"platform":"web","device":"pc","spmid":"333.1330"}',
        if (!clearCookie && activeAccounts.main.isLogin)
          'csrf': activeAccounts.main.csrf,
      },
      options: clearCookie ? ReplyHttp.options : null,
    );
    return res.mapEnvelope(
      (body) => DynamicItemModel.fromJson(
        body['data']['item'] as Map<String, dynamic>,
      ),
    );
  }

  static Future<LoadingState<void>> setTop({
    required Object dynamicId,
  }) async {
    final res = await biliHttp.post(
      Api.setTopDyn,
      queryParameters: {
        'csrf': activeAccounts.main.csrf,
      },
      data: {
        'dyn_str': dynamicId,
      },
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> rmTop({
    required Object dynamicId,
  }) async {
    final res = await biliHttp.post(
      Api.rmTopDyn,
      queryParameters: {
        'csrf': activeAccounts.main.csrf,
      },
      data: {
        'dyn_str': dynamicId,
      },
    );
    return res.acknowledge();
  }

  static Future<LoadingState<ArticleInfoData>> articleInfo({
    required Object cvId,
  }) async {
    final res = await biliHttp.get(
      Api.articleInfo,
      queryParameters: await WbiSign.makSign({
        'id': cvId,
        'mobi_app': 'pc',
        'from': 'web',
        'gaia_source': 'main_web',
      }),
    );
    return res.payload(ArticleInfoData.fromJson);
  }

  static Future<LoadingState<ArticleViewData>> articleView({
    required Object cvId,
  }) async {
    final res = await biliHttp.get(
      Api.articleView,
      queryParameters: await WbiSign.makSign({
        'id': cvId,
        'gaia_source': 'main_web',
        'web_location': '333.976',
      }),
    );
    return res.payload(ArticleViewData.fromJson);
  }

  static Future<LoadingState<DynamicItemModel>> opusDetail({
    required Object opusId,
  }) async {
    final res = await biliHttp.get(
      Api.opusDetail,
      queryParameters: await WbiSign.makSign({
        'timezone_offset': '-480',
        'features': Constants.opusDetailFeatures,
        'id': opusId,
      }),
    );
    return res.payload(DynamicItemModel.fromOpusJson);
  }

  static Future<LoadingState<VoteInfo>> voteInfo(dynamic voteId) async {
    final res = await biliHttp.get(
      Api.voteInfo,
      options: Options(extra: {'account': activeAccounts.main}),
      queryParameters: {'vote_id': voteId},
    );
    return res.mapEnvelope((body) {
      final vote = VoteInfo.fromSeparatedJson(
        body['data'] as Map<String, dynamic>,
      );
      if (vote.voteId == null) throw const Failure('无效的投票id');
      return vote;
    });
  }

  static Future<LoadingState<VoteInfo>> doVote({
    required int voteId,
    required List<int> votes,
    bool anonymous = false,
    int? dynamicId,
  }) async {
    final actor = activeAccounts.main;
    final csrf = actor.csrf;
    final data = {
      'vote_id': voteId,
      'votes': votes,
      'voter_uid': actor.mid,
      'status': anonymous ? 1 : 0,
      'op_bit': 0,
      'dynamic_id': dynamicId ?? 0,
      'csrf_token': csrf,
      'csrf': csrf,
    };
    final res = await biliHttp.post(
      Api.doVote,
      queryParameters: {'csrf': csrf},
      data: data,
      options: Options(
        extra: {'account': actor},
        contentType: Headers.jsonContentType,
      ),
    );
    return res.mapEnvelope(
      (body) =>
          VoteInfo.fromJson(body['data']['vote_info'] as Map<String, dynamic>),
    );
  }

  static Future<LoadingState<TopDetails?>> topicTop({
    CancelToken? cancelToken,
    required Object topicId,
  }) async {
    final res = await biliHttp.get(
      Api.topicTop,
      cancelToken: cancelToken,
      queryParameters: {
        'topic_id': topicId,
        'source': 'Web',
      },
    );
    return res.mapEnvelope((body) {
      final top = body['data']?['top_details'];
      return top == null
          ? null
          : TopDetails.fromJson(top as Map<String, dynamic>);
    });
  }

  static TopicCardList? _topicCards(Map<String, dynamic> body) {
    final cards = body['data']?['topic_card_list'];
    return cards == null
        ? null
        : TopicCardList.fromJson(cards as Map<String, dynamic>);
  }

  static Future<LoadingState<TopicCardList?>> topicFeed({
    CancelToken? cancelToken,
    required Object topicId,
    String? offset,
    required int sortBy,
  }) async {
    final res = await biliHttp.get(
      Api.topicFeed,
      cancelToken: cancelToken,
      queryParameters: {
        'topic_id': topicId,
        'sort_by': sortBy,
        'offset': ?offset,
        'page_size': 20,
        'source': 'Web',
        'features': Constants.dynFeatures,
      },
    );
    return res.mapEnvelope(_topicCards);
  }

  static Future<LoadingState<TopicCardList?>> topicFold({
    CancelToken? cancelToken,
    required Object topicId,
    required int sortBy,
  }) async {
    final res = await biliHttp.get(
      Api.topicFold,
      cancelToken: cancelToken,
      queryParameters: {
        'topic_id': topicId,
        'sort_by': sortBy,
      },
    );
    return res.mapEnvelope(_topicCards);
  }

  static Future<LoadingState<ArticleListData>> articleList({
    required Object id,
  }) async {
    final res = await biliHttp.get(
      Api.articleList,
      queryParameters: {
        'id': id,
        'web_location': 333.1400,
      },
    );
    return res.payload(ArticleListData.fromJson);
  }

  static Future<LoadingState<DynReserveData>> dynReserve({
    required Object? reserveId,
    required Object? curBtnStatus,
    required Object dynamicIdStr,
    required Object? reserveTotal,
  }) async {
    final actor = activeAccounts.main;
    final res = await biliHttp.post(
      Api.dynReserve,
      options: Options(extra: {'account': actor}),
      queryParameters: {
        'csrf': actor.csrf,
      },
      data: {
        'reserve_id': ?reserveId,
        'cur_btn_status': ?curBtnStatus,
        'dynamic_id_str': dynamicIdStr,
        'reserve_total': ?reserveTotal,
      },
    );
    return res.payload(DynReserveData.fromJson);
  }

  static Future<LoadingState<List<TopicItem>?>> dynTopicRcmd({
    int ps = 25,
  }) async {
    final res = await biliHttp.get(
      Api.dynTopicRcmd,
      queryParameters: {
        'source': 'Web',
        'page_size': ps,
        'web_location': 333.1365,
      },
    );
    return res.mapEnvelope(
      (body) => (body['data']?['topic_items'] as List?)
          ?.map((e) => TopicItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static Future<LoadingState<List<OpusPicModel>?>> dynPic(dynamic id) async {
    final res = await biliHttp.get(
      Api.dynPic,
      queryParameters: {
        'id': id,
        'web_location': 333.1368,
      },
    );
    return res.mapEnvelope(
      (body) => (body['data'] as List?)
          ?.map((e) => OpusPicModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static Future<LoadingState<List<MentionGroup>?>> dynMention({
    CancelToken? cancelToken,
    String? keyword,
  }) async {
    final res = await biliHttp.get(
      Api.dynMention,
      cancelToken: cancelToken,
      queryParameters: {
        if (keyword != null && keyword.isNotEmpty) 'keyword': keyword,
        'web_location': 333.1365,
      },
    );
    return res.mapEnvelope(
      (body) =>
          DynMentionData.fromJson(body['data'] as Map<String, dynamic>).groups,
    );
  }

  static Future<LoadingState<int?>> createVote(VoteInfo voteInfo) async {
    final res = await biliHttp.post(
      Api.createVote,
      queryParameters: {'csrf': activeAccounts.main.csrf},
      data: {'vote_info': voteInfo.toJson()},
    );
    return res.mapEnvelope((body) => body['data']?['vote_id'] as int?);
  }

  static Future<LoadingState<int?>> updateVote(VoteInfo voteInfo) async {
    final res = await biliHttp.post(
      Api.updateVote,
      queryParameters: {'csrf': activeAccounts.main.csrf},
      data: {'vote_info': voteInfo.toJson()},
    );
    return res.mapEnvelope((body) => body['data']?['vote_id'] as int?);
  }

  static Future<LoadingState<int?>> createReserve({
    int subType = 0,
    required String title,
    required int livePlanStartTime,
  }) async {
    final res = await biliHttp.post(
      Api.createReserve,
      data: {
        'type': 2,
        'sub_type': subType,
        'from': 1,
        'title': title,
        'live_plan_start_time': livePlanStartTime,
        'csrf': activeAccounts.main.csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.mapEnvelope((body) => body['data']?['sid'] as int?);
  }

  static Future<LoadingState<int?>> updateReserve({
    int subType = 0,
    required String title,
    required int livePlanStartTime,
    required int sid,
  }) async {
    final res = await biliHttp.post(
      Api.updateReserve,
      data: {
        'type': 2,
        'sub_type': subType,
        'from': 1,
        'title': title,
        'live_plan_start_time': livePlanStartTime,
        'id': sid,
        'csrf': activeAccounts.main.csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.mapEnvelope((body) => body['data']?['sid'] as int?);
  }

  static Future<LoadingState<ReserveInfoData>> reserveInfo({
    required dynamic sid,
  }) async {
    final res = await biliHttp.get(
      Api.reserveInfo,
      queryParameters: {
        'from': 1,
        'id': sid,
        'web_location': 333.1365,
      },
    );
    return res.payload(ReserveInfoData.fromJson);
  }

  static Future<LoadingState<List<FolloweeVote>?>> followeeVotes({
    required dynamic voteId,
  }) async {
    final res = await biliHttp.get(
      Api.followeeVotes,
      options: Options(extra: {'account': activeAccounts.main}),
      queryParameters: {
        'vote_id': voteId,
      },
    );
    return res.mapEnvelope(
      (body) => (body['data']?['votes'] as List?)
          ?.map((e) => FolloweeVote.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static Future<LoadingState<void>> dynPrivatePubSetting({
    required Object dynId,
    int? dynType,
    required String action,
  }) async {
    final actor = activeAccounts.main;
    final res = await biliHttp.post(
      Api.dynPrivatePubSetting,
      queryParameters: {
        'platform': 'web',
        'csrf': actor.csrf,
      },
      data: {
        "object_id": jsonEncode({
          "dyn_id": dynId.toString(),
          "dyn_type": ?dynType,
        }),
        "action": action,
      },
      options: Options(
        extra: {'account': actor},
        contentType: Headers.jsonContentType,
      ),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<BubbleData>> bubble({
    required Object tribeId,
    Object? categoryId,
    int? sortType,
    required int page,
  }) async {
    final res = await biliHttp.get(
      Api.bubble,
      queryParameters: {
        'tribee_id': tribeId,
        'category_id': ?categoryId,
        'sort_type': ?sortType,
        'page_size': 20,
        'page_num': page,
        'web_location': 333.40165,
        'x-bili-device-req-json':
            '{"platform":"web","device":"pc","spmid":"333.40165"}',
      },
    );
    return res.payload(BubbleData.fromJson);
  }

  static Future<LoadingState<DynReactionData>> dynReaction({
    required Object id,
    String? offset,
  }) async {
    final res = await biliHttp.get(
      Api.dynReaction,
      queryParameters: {
        'id': id,
        'offset': ?offset,
        'web_location': 333.1369,
      },
    );
    return res.payload(DynReactionData.fromJson);
  }
}
