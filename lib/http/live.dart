import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:hashlib/hashlib.dart' show sha3_384, sha3_512, blake2b512;

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/common/live/live_contribution_rank_type.dart';
import 'package:pilinarafuture/models/common/live/live_search_type.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_item.dart';
import 'package:pilinarafuture/models_new/live/live_area_list/area_list.dart';
import 'package:pilinarafuture/models_new/live/live_config_plugs/data.dart';
import 'package:pilinarafuture/models_new/live/live_contribution_rank/data.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';
import 'package:pilinarafuture/models_new/live/live_dm_info/data.dart';
import 'package:pilinarafuture/models_new/live/live_emote/data.dart';
import 'package:pilinarafuture/models_new/live/live_emote/datum.dart';
import 'package:pilinarafuture/models_new/live/live_fans_medal/data.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/data.dart';
import 'package:pilinarafuture/models_new/live/live_follow/data.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/data.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/medal.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/shield_user_list.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/data.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/data.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/data.dart';
import 'package:pilinarafuture/models_new/live/live_search/data.dart';
import 'package:pilinarafuture/models_new/live/live_second_list/data.dart';
import 'package:pilinarafuture/models_new/live/live_superchat/data.dart';
import 'package:pilinarafuture/models_new/live/room_board.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/app_sign.dart';
import 'package:pilinarafuture/utils/wbi_sign.dart';

abstract final class LiveHttp {
  static Account get recommend => activeAccounts.get(AccountType.recommend);

  static Future<LoadingState<void>> sendLiveMsg({
    required Object roomId,
    required Object msg,
    Object? dmType,
    Object? emoticonOptions,
    int replyMid = 0,
    String replayDmid = '',
  }) async {
    final actor = activeAccounts.main;
    final csrf = actor.csrf;
    final res = await biliHttp.post(
      Api.sendLiveMsg,
      options: Options(extra: {'account': actor}),
      queryParameters: await WbiSign.makSign({'web_location': 444.8}),
      data: FormData.fromMap({
        'bubble': 0,
        'msg': msg,
        'color': 16777215,
        'mode': 1,
        'dm_type': ?dmType,
        if (emoticonOptions != null)
          'emoticonOptions': emoticonOptions
        else ...{
          'room_type': 0,
          'jumpfrom': 0,
          'reply_mid': replyMid,
          'reply_attr': 0,
          'replay_dmid': replayDmid,
          'statistics': '{"appId":100,"platform":5}',
          'reply_type': 0,
          'reply_uname': '',
        },
        'fontsize': 25,
        'rnd': DateTime.now().millisecondsSinceEpoch ~/ 1000,
        'roomid': roomId,
        'csrf': csrf,
        'csrf_token': csrf,
      }),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<RoomPlayInfoData>> liveRoomInfo({
    required Object roomId,
    int? qn,
    bool onlyAudio = false,
  }) async {
    final res = await biliHttp.get(
      Api.liveRoomInfo,
      queryParameters: await WbiSign.makSign({
        'room_id': roomId,
        'protocol': '0,1',
        'format': '0,1,2',
        'codec': '0,1,2',
        'qn': ?qn,
        'platform': 'web',
        'ptype': 8,
        'dolby': 5,
        'panorama': 1,
        if (onlyAudio) 'only_audio': 1,
        'web_location': 444.8,
      }),
    );
    return res.payload(RoomPlayInfoData.fromJson);
  }

  static Future<LoadingState<RoomInfoH5Data>> liveRoomInfoH5({
    required Object roomId,
  }) async {
    final res = await biliHttp.get(
      Api.liveRoomInfoH5,
      queryParameters: {'room_id': roomId},
    );
    return res.payload(RoomInfoH5Data.fromJson);
  }

  static Future<LoadingState<List<DanmakuMsg>?>> liveRoomDmPrefetch({
    required bool showMedal,
    required Object roomId,
    CancelToken? cancelToken,
  }) async {
    final res = await biliHttp.get(
      Api.liveRoomDmPrefetch,
      cancelToken: cancelToken,
      queryParameters: {'roomid': roomId},
      options: Options(
        headers: {
          'referer': 'https://live.bilibili.com/$roomId',
          'user-agent': BrowserUa.pc,
        },
      ),
    );
    return res.mapEnvelope(
      (body) => (body['data']?['room'] as List?)
          ?.map(
            (e) => DanmakuMsg.fromPrefetch(
              e as Map<String, dynamic>,
              showMedal: showMedal,
            ),
          )
          .toList(),
    );
  }

  static Future<LoadingState<LiveDmInfoData>> liveRoomGetDanmakuToken({
    required Object roomId,
    CancelToken? cancelToken,
  }) async {
    final res = await biliHttp.get(
      Api.liveRoomDmToken,
      cancelToken: cancelToken,
      queryParameters: await WbiSign.makSign({
        'id': roomId,
        'web_location': 444.8,
      }),
    );
    return res.payload(LiveDmInfoData.fromJson);
  }

  static Future<LoadingState<List<LiveEmoteDatum>?>> getLiveEmoticons({
    required int roomId,
  }) async {
    final res = await biliHttp.get(
      Api.getLiveEmoticons,
      queryParameters: {
        'platform': 'pc',
        'room_id': roomId,
      },
    );
    return res.mapEnvelope(
      (body) =>
          LiveEmoteData.fromJson(body['data'] as Map<String, dynamic>).data,
    );
  }

  static Future<LoadingState<LiveIndexData>> liveFeedIndex({
    required int pn,
    bool moduleSelect = false,
  }) async {
    final params = {
      'access_key': ?recommend.accessKey,
      'channel': 'master',
      'actionKey': 'appkey',
      'build': 8430300,
      'version': '8.43.0',
      'c_locale': 'zh_CN',
      'device': 'android',
      'device_name': 'android',
      'device_type': 0,
      'fnval': 912,
      'disable_rcmd': 0,
      'https_url_req': 1,
      if (moduleSelect) 'module_select': 1,
      'mobi_app': 'android',
      'network': 'wifi',
      'page': pn,
      'platform': 'android',
      if (recommend.isLogin) 'relation_page': 1,
      's_locale': 'zh_CN',
      'scale': 2,
      'statistics': Constants.statisticsApp,
    };
    AppSign.appSign(params);
    final res = await biliHttp.get(
      Api.liveFeedIndex,
      queryParameters: params,
      options: Options(
        headers: {
          'buvid': recommend.buvid,
          'fp_local': '1111111111111111111111111111111111111111111111111111111111111111',
          'fp_remote': '1111111111111111111111111111111111111111111111111111111111111111',
          'session_id': '11111111',
          'env': 'prod',
          'app-key': 'android',
          'User-Agent': Constants.userAgentApp,
          'x-bili-trace-id': Constants.traceId,
          'x-bili-aurora-eid': '',
          'x-bili-aurora-zone': '',
          'bili-http-engine': 'cronet',
        },
      ),
    );
    return res.mapEnvelope(
      (body) => LiveIndexData.fromJson(
        body['data'] as Map<String, dynamic>,
        visibility: people.visibility,
      ),
    );
  }

  static Future<LoadingState<LiveFollowData>> liveFollow(int page) async {
    final res = await biliHttp.get(
      Api.liveFollow,
      queryParameters: {
        'page': page,
        'page_size': 9,
        'ignoreRecord': 1,
        'hit_ab': true,
      },
    );
    return res.payload(LiveFollowData.fromJson);
  }

  static Future<LoadingState<LiveSecondData>> liveSecondList({
    required int pn,
    required Object? areaId,
    required Object? parentAreaId,
    String? sortType,
  }) async {
    final params = {
      'access_key': ?recommend.accessKey,
      'actionKey': 'appkey',
      'channel': 'master',
      'area_id': ?areaId,
      'parent_area_id': ?parentAreaId,
      'build': 8430300,
      'version': '8.43.0',
      'c_locale': 'zh_CN',
      'device': 'android',
      'device_name': 'android',
      'device_type': 0,
      'fnval': 912,
      'disable_rcmd': 0,
      'https_url_req': 1,
      'mobi_app': 'android',
      'module_select': 0,
      'network': 'wifi',
      'page': pn,
      'page_size': 20,
      'platform': 'android',
      'qn': 0,
      'sort_type': ?sortType,
      'tag_version': 1,
      's_locale': 'zh_CN',
      'scale': 2,
      'statistics': Constants.statisticsApp,
    };
    AppSign.appSign(params);
    final res = await biliHttp.get(
      Api.liveSecondList,
      queryParameters: params,
      options: Options(
        headers: {
          'buvid': recommend.buvid,
          'fp_local': '1111111111111111111111111111111111111111111111111111111111111111',
          'fp_remote': '1111111111111111111111111111111111111111111111111111111111111111',
          'session_id': '11111111',
          'env': 'prod',
          'app-key': 'android',
          'User-Agent': Constants.userAgentApp,
          'x-bili-trace-id': Constants.traceId,
          'x-bili-aurora-eid': '',
          'x-bili-aurora-zone': '',
          'bili-http-engine': 'cronet',
        },
      ),
    );
    return res.mapEnvelope(
      (body) => LiveSecondData.fromJson(
        body['data'] as Map<String, dynamic>,
        visibility: people.visibility,
      ),
    );
  }

  static Map<String, dynamic> get _areaParams => {
    'actionKey': 'appkey',
    'build': 8430300,
    'channel': 'master',
    'version': '8.43.0',
    'c_locale': 'zh_CN',
    'device': 'android',
    'disable_rcmd': 0,
    'mobi_app': 'android',
    'platform': 'android',
    's_locale': 'zh_CN',
    'statistics': Constants.statisticsApp,
  };

  static Future<LoadingState<List<AreaList>?>> liveAreaList({
    CancelToken? cancelToken,
  }) async {
    final params = {
      'access_key': ?recommend.accessKey,
      ..._areaParams,
    };
    AppSign.appSign(params);
    final res = await biliHttp.get(
      Api.liveAreaList,
      cancelToken: cancelToken,
      queryParameters: params,
    );
    return res.mapEnvelope(
      (body) => (body['data']?['list'] as List?)
          ?.map((e) => AreaList.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static Future<LoadingState<List<AreaItem>>> getLiveFavTag({
    CancelToken? cancelToken,
  }) async {
    final actor = activeAccounts.main;
    final params = {
      'access_key': ?actor.accessKey,
      ..._areaParams,
    };
    AppSign.appSign(params);
    final res = await biliHttp.get(
      Api.getLiveFavTag,
      cancelToken: cancelToken,
      options: Options(extra: {'account': actor}),
      queryParameters: params,
    );

    return res.mapEnvelope(
      (body) =>
          (body['data']?['tags'] as List?)
              ?.map((e) => AreaItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          <AreaItem>[],
    );
  }

  static Future<LoadingState<void>> setLiveFavTag({
    required String ids,
  }) async {
    final actor = activeAccounts.main;
    final access = actor.accessKey;
    if (access == null || access.isEmpty) {
      return Failure(tr('live.area.signIn'), kind: FailureKind.unavailable);
    }
    final data = {
      'tags': ids,
      'access_key': access,
      ..._areaParams,
    };
    AppSign.appSign(data);
    final res = await biliHttp.post(
      Api.setLiveFavTag,
      data: data,
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        extra: {'account': actor},
      ),
    );

    return res.acknowledge();
  }

  static Future<LoadingState<List<AreaItem>?>> liveRoomAreaList({
    required Object parentid,
  }) async {
    final params = {
      'access_key': ?recommend.accessKey,
      'actionKey': 'appkey',
      'build': 8430300,
      'channel': 'master',
      'version': '8.43.0',
      'c_locale': 'zh_CN',
      'device': 'android',
      'disable_rcmd': 0,
      'need_entrance': 1,
      'parent_id': parentid,
      'source_id': 2,
      'mobi_app': 'android',
      'platform': 'android',
      's_locale': 'zh_CN',
      'statistics': Constants.statisticsApp,
    };
    AppSign.appSign(params);
    final res = await biliHttp.get(
      Api.liveRoomAreaList,
      queryParameters: params,
    );
    return res.mapEnvelope(
      (body) => (body['data'] as List?)
          ?.map((e) => AreaItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  static Future<LoadingState<LiveSearchData>> liveSearch({
    required int page,
    required String keyword,
    required LiveSearchType type,
  }) async {
    final params = {
      'access_key': ?recommend.accessKey,
      'actionKey': 'appkey',
      'build': 8430300,
      'channel': 'master',
      'version': '8.43.0',
      'c_locale': 'zh_CN',
      'device': 'android',
      'page': page,
      'pagesize': 30,
      'keyword': keyword,
      'disable_rcmd': 0,
      'mobi_app': 'android',
      'platform': 'android',
      's_locale': 'zh_CN',
      'statistics': Constants.statisticsApp,
      'type': type.name,
    };
    AppSign.appSign(params);
    // 绕过 Dio 的 queryParameters 编码（会把空格变成 +）
    // 复用 AppSign.makeQuery 保证排序、编码与签名计算完全一致（空格→%20）
    final res = await biliHttp.get(
      '${Api.liveSearch}?${AppSign.makeQuery(params)}',
    );
    return res.payload(LiveSearchData.fromJson);
  }

  static Future<LoadingState<LiveInfoByUserData>> getLiveInfoByUser(
    Object roomId,
  ) async {
    final res = await biliHttp.get(
      Api.getLiveInfoByUser,
      queryParameters: await WbiSign.makSign({
        'room_id': roomId,
        'from': 0,
        'not_mock_enter_effect': 1,
        'web_location': 444.8,
      }),
    );
    return res.payload(LiveInfoByUserData.fromJson);
  }

  static Future<LoadingState<void>> liveSetSilent({
    required String type,
    required int level,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.liveSetSilent,
      data: {
        'type': type,
        'level': level,
        'csrf': csrf,
        'csrf_token': csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> addShieldKeyword({
    required String keyword,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.addShieldKeyword,
      data: {
        'keyword': keyword,
        'csrf': csrf,
        'csrf_token': csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> delShieldKeyword({
    required String keyword,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.delShieldKeyword,
      data: {
        'keyword': keyword,
        'csrf': csrf,
        'csrf_token': csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<ShieldUserList>> liveShieldUser({
    required Object uid,
    required Object roomid,
    required int type,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.liveShieldUser,
      data: {
        'uid': uid,
        'roomid': roomid,
        'type': type,
        'csrf': csrf,
        'csrf_token': csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.payload(ShieldUserList.fromJson);
  }

  static Future<LoadingState<void>> liveLikeReport({
    required int clickTime,
    required Object roomId,
    required Object uid,
    Object? anchorId,
  }) async {
    final res = await biliHttp.post(
      Api.liveLikeReport,
      data: await WbiSign.makSign({
        'click_time': clickTime,
        'room_id': roomId,
        'uid': uid,
        'anchor_id': ?anchorId,
        'web_location': 444.8,
        'csrf': activeAccounts.heartbeat.csrf,
      }),
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  @pragma('vm:notify-debugger-on-exception')
  static Future<LoadingState<SuperChatData>> superChatMsg(
    int roomId, {
    CancelToken? cancelToken,
  }) async {
    final res = await biliHttp.get(
      Api.superChatMsg,
      cancelToken: cancelToken,
      queryParameters: {
        'room_id': roomId,
      },
    );
    return res.mapEnvelope(
      (body) => SuperChatData.fromJson(
        body['data'] as Map<String, dynamic>,
        roomId,
        showMedal: prefs.read(K.showMedal),
      ),
    );
  }

  static Future<LoadingState<void>> liveDmReport({
    required int roomId,
    required Object mid,
    required String msg,
    required String reason,
    required int reasonId,
    required int dmType,
    required Object idStr,
    required Object ts,
    required Object sign,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final data = {
      'id': 0,
      'roomid': roomId,
      'tuid': mid,
      'msg': msg,
      'reason': reason,
      'ts': ts,
      'sign': sign,
      'reason_id': reasonId,
      'token': '',
      'dm_type': dmType,
      'id_str': idStr,
      'csrf_token': csrf,
      'csrf': csrf,
      'visit_id': '',
    };
    final res = await biliHttp.post(
      Api.liveDmReport,
      data: data,
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<RoomBoardData> roomBoard(
    RoomBoard board,
    int roomId,
    int ruid,
  ) async {
    final url = switch (board) {
      RoomBoard.hot || RoomBoard.newcomers => Api.liveHotRank,
      RoomBoard.popular => Api.livePopularRank,
      RoomBoard.views => Api.liveViews,
    };
    final res = await biliHttp.get(
      url,
      queryParameters: {
        'ruid': ruid,
        if (board != RoomBoard.popular) 'room_id': roomId,
        if (board == RoomBoard.hot || board == RoomBoard.newcomers) ...{
          'platform': 'web',
          'sub_rank_type': board == RoomBoard.hot ? 1 : 2,
        } else
          'uid': activeAccounts.main.mid,
        if (board == RoomBoard.popular) ...{
          'clientType': 'web',
          'rank_type': 1,
        },
      },
    );
    return res
        .mapEnvelope(
          (body) => RoomBoardData.fromJson(
            body['data'] as Map<String, dynamic>,
            board,
            roomId,
          ),
        )
        .data;
  }

  static Future<LoadingState<LiveContributionRankData>> liveContributionRank({
    required Object ruid,
    required Object roomId,
    required int page,
    required LiveContributionRankType type,
  }) async {
    final res = await biliHttp.get(
      Api.liveContributionRank,
      queryParameters: await WbiSign.makSign({
        'ruid': ruid,
        'room_id': roomId,
        'page': page,
        'page_size': 100,
        'type': type.name,
        'switch': type.sw1tch,
        'platform': 'web',
        'web_location': 444.8,
      }),
    );
    return res.payload(LiveContributionRankData.fromJson);
  }

  static Future<LoadingState<void>> superChatReport({
    required int id,
    required Object roomId,
    required Object uid,
    required String msg,
    required String reason,
    required int ts,
    required String token,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.superChatReport,
      data: {
        'id': id,
        'roomid': roomId,
        'uid': uid,
        'msg': msg,
        'reason': reason,
        'ts': ts,
        'sign': '',
        'reason_id': reason,
        'token': token,
        'id_str': id.toString(),
        'csrf_token': csrf,
        'csrf': csrf,
        'visit_id': '',
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<MedalWallData>> liveMedalWall({
    required Object mid,
  }) async {
    final res = await biliHttp.get(
      Api.liveMedalWall,
      queryParameters: {'target_id': mid},
    );
    return res.payload(MedalWallData.fromJson);
  }

  // 直播心跳 - 使用 Constants 中的 appKey/appSec

  // 会话级标识，每次进入直播间生成
  static String? _hbUuid;
  static String? _hbClickId;
  static int _hbSeqId = 0;
  static Timer? _heartbeatTimer;

  static Object? _heartbeatOwner;

  static void startLiveHeartbeat(
    int roomId,
    int upId, {
    required Object owner,
  }) {
    if (identical(_heartbeatOwner, owner) && _heartbeatTimer != null) return;
    _heartbeatTimer?.cancel();
    _heartbeatOwner = owner;
    _hbUuid = _generateUuidV4();
    _hbClickId = _generateUuidV4();
    _hbSeqId = 0;
    _mobileHeartBeat(roomId: roomId, upId: upId);
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _mobileHeartBeat(roomId: roomId, upId: upId),
    );
  }

  static void cancelLiveHeartbeat({required Object owner}) {
    if (!identical(_heartbeatOwner, owner)) return;
    _heartbeatOwner = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _hbUuid = null;
    _hbClickId = null;
    _hbSeqId = 0;
  }

  static String _generateUuidV4() {
    final random = Random();
    return '${_hex(random, 8)}-${_hex(random, 4)}-4${_hex(random, 3)}-'
        '${_hexVariant(random)}${_hex(random, 3)}-${_hex(random, 12)}';
  }

  static String _hex(Random random, int length) {
    return List.generate(
      length,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }

  static String _hexVariant(Random random) {
    return (8 + random.nextInt(4)).toRadixString(16);
  }

  static String _randomString(int length) {
    const chars =
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(
      length,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
  }

  static String _clientSign(Map<String, dynamic> data) {
    var d = jsonEncode(data);
    // SHA-512 -> SHA3-512 -> SHA-384 -> SHA3-384 -> BLAKE2b-512
    d = sha512.convert(utf8.encode(d)).toString();
    d = sha3_512.hex(utf8.encode(d));
    d = sha384.convert(utf8.encode(d)).toString();
    d = sha3_384.hex(utf8.encode(d));
    d = blake2b512.hex(utf8.encode(d));
    return d;
  }

  static Future<LoadingState<void>> _mobileHeartBeat({
    required int roomId,
    required int upId,
  }) async {
    final uuid = _hbUuid;
    final clickId = _hbClickId;
    if (uuid == null || clickId == null) {
      return const Failure('heartbeat not initialized');
    }

    _hbSeqId++;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    final data = <String, dynamic>{
      'platform': 'android',
      'uuid': uuid,
      'buvid': _randomString(37).toUpperCase(),
      'seq_id': '$_hbSeqId',
      'room_id': '$roomId',
      'parent_id': '6',
      'area_id': '283',
      'timestamp': '${now - 60}',
      'secret_key': 'axoaadsffcazxksectbbb',
      'watch_time': '60',
      'up_id': '$upId',
      'up_level': '40',
      'jump_from': '30000',
      'gu_id': _randomString(43).toLowerCase(),
      'play_type': '0',
      'play_url': '',
      's_time': '0',
      'data_behavior_id': '',
      'data_source_id': '',
      'up_session': 'l:one:live:record:$roomId:${now - 88888}',
      'visit_id': _randomString(32).toLowerCase(),
      'watch_status': '',
      'click_id': clickId,
      'session_id': '',
      'player_type': '0',
      'client_ts': '$now',
    };

    // client_sign: 固定哈希链
    final cs = _clientSign(Map<String, dynamic>.from(data));
    data['client_sign'] = cs;

    // AppSign
    final accessKey = activeAccounts.heartbeat.accessKey;
    if (accessKey != null) {
      data['access_key'] = accessKey;
    }
    data['actionKey'] = 'appkey';
    AppSign.appSign(data);

    try {
      final res = await biliHttp.post(
        Api.mobileHeartBeat,
        data: data,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          extra: {'account': activeAccounts.heartbeat},
          headers: {'user-agent': Constants.userAgent},
        ),
      );
      return res.acknowledge(fallback: 'heartbeat failed');
    } on Failure catch (error) {
      return error;
    } catch (_) {
      return malformedResponse();
    }
  }

  static Future<LoadingState<void>> liveFeedback(
    Object roomId,
    Object id,
    String type, {
    int page = 1,
  }) async {
    final params = {
      'access_key': ?recommend.accessKey,
      'actionKey': 'appkey',
      'build': 8430300,
      'channel': 'master',
      'c_locale': 'zh_CN',
      'device': 'android',
      'disable_rcmd': 0,
      'mobi_app': 'android',
      'platform': 'android',
      's_locale': 'zh_CN',
      'statistics': Constants.statisticsApp,
      'version': '8.43.0',
      'id': id,
      'id_type': type,
      'room_id': roomId,
      'type': 'dislike',
      'page': page,
    };
    AppSign.appSign(params);
    final res = await biliHttp.get(
      Api.liveFeedback,
      queryParameters: params,
    );
    return res.acknowledge();
  }

  static Future<LoadingState<String?>> liveMedalName(Object uid) async {
    final res = await biliHttp.get(
      Api.liveMasterInfo,
      queryParameters: {'uid': uid},
    );
    return res.mapEnvelope((body) => body['data']['medal_name'] as String);
  }

  static Future<LoadingState<FansMedalData>> fansMedalPanel({
    required int page,
    int pageSize = 20,
    Object? roomId,
    Object? targetId, // ruid
  }) async {
    final res = await biliHttp.get(
      Api.fansMedalPanel,
      queryParameters: {
        'page': page,
        'page_size': pageSize,
        'room_id': ?roomId,
        'target_id': ?targetId,
      },
    );
    return res.payload(FansMedalData.fromJson);
  }

  static Future<LoadingState<Medal>> userMedalInfo({
    required Object uid,
    required Object upId,
  }) async {
    final res = await biliHttp.get(
      Api.userMedalInfo,
      queryParameters: {
        'uid': uid,
        'up_uid': upId,
      },
    );
    return res.payload(Medal.fromJson);
  }

  static Future<LoadingState<void>> wearFansMedal({
    required Object medalId,
  }) async {
    final actor = activeAccounts.main;
    final csrf = actor.csrf;
    final res = await biliHttp.post(
      Api.wearFansMedal,
      data: {
        'medal_id': medalId,
        'target_id': 0,
        'room_id': 0,
        'csrf_token': csrf,
        'csrf': csrf,
      },
      options: Options(
        extra: {'account': actor},
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> takeOffFansMedal() async {
    final actor = activeAccounts.main;
    final csrf = actor.csrf;
    final res = await biliHttp.post(
      Api.takeOffFansMedal,
      data: {
        'target_id': 0,
        'room_id': 0,
        'csrf_token': csrf,
        'csrf': csrf,
      },
      options: Options(
        extra: {'account': actor},
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<void>> delFansMedal({
    required Object medalId,
  }) async {
    final csrf = activeAccounts.main.csrf;
    final res = await biliHttp.post(
      Api.delFansMedal,
      data: {
        'medal_id': medalId,
        'csrf_token': csrf,
        'csrf': csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<ConfigPlusData>> liveConfigPlugs() async {
    final res = await biliHttp.get(Api.liveConfigPlugs);
    return res.payload(ConfigPlusData.fromJson);
  }

  static Future<LoadingState<void>> liveEditPlugs({
    required String key,
    required int status,
  }) async {
    final actor = activeAccounts.main;
    final csrf = actor.csrf;
    final res = await biliHttp.post(
      Api.liveEditPlugs,
      data: {
        'key': key,
        'status': status,
        'csrf_token': csrf,
        'csrf': csrf,
      },
      options: Options(
        extra: {'account': actor},
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    return res.acknowledge();
  }
}
