import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/bangumi_roaming.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/endpoint.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/pgc_lcf.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/models_new/popular/popular_precious/data.dart';
import 'package:pilinarafuture/models_new/popular/popular_series_list/list.dart';
import 'package:pilinarafuture/models_new/popular/popular_series_one/data.dart';
import 'package:pilinarafuture/models_new/triple/pgc_triple.dart';
import 'package:pilinarafuture/models_new/triple/ugc_triple.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_note_list/data.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/data.dart';
import 'package:pilinarafuture/models_new/video/video_relation/data.dart';
import 'package:pilinarafuture/models_new/video/video_shot/data.dart';
import 'package:pilinarafuture/settings/roaming.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/app_sign.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/wbi_sign.dart';

/// view层根据 status 判断渲染逻辑
abstract final class VideoHttp {
  // 视频流
  @pragma('vm:notify-debugger-on-exception')
  static Future<LoadingState<PlayUrlModel>> videoUrl({
    CancelToken? cancelToken,
    int? avid,
    String? bvid,
    required int cid,
    required int qn,
    Object? epid,
    Object? seasonId,
    required bool tryLook,
    required VideoType videoType,
    String? language,
    bool voiceBalance = false,
    bool fallback = false,
  }) async {
    Future<LoadingState<PlayUrlModel>> playbackError(
      int? code,
      String? message,
    ) async {
      final original = _parseVideoErr(code, message);
      if (videoType != .pgc ||
          epid == null ||
          !prefs.read(K.bangumiRoamingEnabled) ||
          (prefs.bangumiRegionServers.isEmpty &&
              prefs.read(K.bangumiRoamingUrl).isEmpty) ||
          !BangumiRoaming.isRegionRestricted(code, message)) {
        return Failure(original, code: code);
      }
      return BangumiRoaming.playUrl(
        address: prefs.read(K.bangumiRoamingUrl),
        episodeId: epid.toString(),
        cid: cid,
        qn: qn,
        avid: avid,
        bvid: bvid,
      );
    }

    final dmImgStr = ClientIds.imageParameter(16, 64);
    final dmCoverImgStr = ClientIds.imageParameter(32, 128);
    final params = await WbiSign.makSign({
      'avid': ?avid,
      'bvid': ?bvid,
      'ep_id': ?epid,
      'season_id': ?seasonId,
      'cid': cid,
      'qn': qn,
      // 获取所有格式的视频
      'fnval': 4048,
      'fourk': 1,
      'fnver': 0,
      'voice_balance': voiceBalance ? 1 : 0,
      'gaia_source': 'pre-load',
      'isGaiaAvoided': true,
      'web_location': 1315873,
      if (videoType != .ugc && !fallback) ...{
        'biz_type': ?videoType.bizType,
        'scene': 'normal',
        'from_client': 'BROWSER',
        'drm_tech_type': 0,
        'app_id': 100,
      },
      // 免登录查看1080p
      if (tryLook) 'try_look': 1,
      'dm_img_list': '[]',
      'dm_img_str': dmImgStr,
      'dm_cover_img_str': dmCoverImgStr,
      'dm_img_inter': '{"ds":[],"wh":[0,0,0],"of":[0,0,0]}',
      'cur_language': ?language,
    });

    try {
      final res = await biliHttp.get(
        fallback ? videoType.fallbackApi : videoType.api,
        cancelToken: cancelToken,
        queryParameters: params,
      );

      final problem = res.failure;
      if (problem?.kind == FailureKind.cancelled) return problem!;
      if (problem == null) {
        late PlayUrlModel data;
        switch (videoType) {
          case .ugc:
            data = PlayUrlModel.fromJson(
              res.data['data'] as Map<String, dynamic>,
            );

          // ogv
          case .pgc || .pugv when !fallback:
            final result = res.data['data'];
            final videoInfo = result['video_info'] as Map<String, dynamic>?;
            if (videoInfo != null) {
              data = PlayUrlModel.fromJson(videoInfo);
              final progress = result['watch_progress'];
              if (progress != null) {
                data.lastPlayTime =
                    (progress['current_watch_progress'] ??
                            progress['current_progress'])
                        as int?;
              }
            } else if (videoType == .pgc &&
                BangumiRoaming.hasAreaLimitPanel(result['plugins'])) {
              return await playbackError(6002003, '当前地区无法播放该番剧');
            } else if (result['arc']?['is_drm'] == true) {
              return await videoUrl(
                cancelToken: cancelToken,
                avid: avid,
                bvid: bvid,
                cid: cid,
                qn: qn,
                epid: epid,
                seasonId: seasonId,
                tryLook: tryLook,
                videoType: videoType,
                language: language,
                voiceBalance: voiceBalance,
                fallback: true,
              );
            } else {
              final reason = result['not_playable_reason'];
              if (reason != null) {
                return await playbackError(
                  reason['code'] as int?,
                  reason['message'] as String?,
                );
              } else {
                return const Failure('B 站未返回可播放的视频流');
              }
            }

          case .pgc || .pugv:
            final result =
                res.data[videoType == .pgc ? 'result' : 'data']
                    as Map<String, dynamic>;
            final info = videoType == .pgc
                ? result['video_info'] as Map<String, dynamic>
                : result;
            data = PlayUrlModel.fromJson(info)
              ..lastPlayTime =
                  result['play_view_business_info']?['user_status']?['watch_progress']?['current_watch_progress']
                      as int?;
        }
        return Success(data);
      } else if (epid != null && videoType == .ugc) {
        return await videoUrl(
          cancelToken: cancelToken,
          avid: avid,
          bvid: bvid,
          cid: cid,
          qn: qn,
          epid: epid,
          seasonId: seasonId,
          tryLook: tryLook,
          videoType: .pgc,
          language: language,
          voiceBalance: voiceBalance,
          fallback: fallback,
        );
      }
      if (problem.kind != FailureKind.business) return problem;
      return await playbackError(problem.code, problem.errMsg);
    } on Failure catch (problem) {
      return problem;
    } catch (_) {
      return malformedResponse();
    }
  }

  static String _parseVideoErr(int? code, String? msg) {
    return switch (code) {
      -404 => '视频不存在或已被删除',
      87008 => '当前视频可能是专属视频，可能需包月充电观看($msg})',
      _ => '错误($code): $msg',
    };
  }

  // 视频信息 标题、简介
  static Future<LoadingState<VideoDetailData>> videoIntro({
    CancelToken? cancelToken,
    required String bvid,
  }) async {
    final res = await biliHttp.get(
      Api.videoIntro,
      cancelToken: cancelToken,
      queryParameters: await WbiSign.makSign({'bvid': bvid}),
    );
    return res.payload(VideoDetailData.fromJson);
  }

  static Future<LoadingState<VideoRelation>> videoRelation({
    CancelToken? cancelToken,
    required String bvid,
  }) async {
    final res = await biliHttp.get(
      Api.videoRelation,
      cancelToken: cancelToken,
      queryParameters: {'aid': IdUtils.bv2av(bvid), 'bvid': bvid},
    );
    return res.payload(VideoRelation.fromJson);
  }

  // 获取点赞/投币/收藏状态 pgc
  static Future<LoadingState<PgcLCF>> pgcLikeCoinFav({
    required Object epId,
  }) async {
    final res = await biliHttp.get(
      Api.pgcLikeCoinFav,
      queryParameters: {'ep_id': epId},
    );
    return res.payload(PgcLCF.fromJson);
  }

  // 投币（视频 avtype: 1，专栏 avtype: 2；专栏必须传 upid 即作者 mid）
  static Future<LoadingState<void>> coinVideo({
    required Object aid,
    required int multiply,
    int selectLike = 0,
    int avtype = 1,
    Object? upid,
    String? referer,
  }) async {
    final hasAccessKey = !activeAccounts.main.accessKey.isNullOrEmpty;
    final options = Options(
      contentType: Headers.formUrlEncodedContentType,
      headers: hasAccessKey
          ? null
          : {
              'origin': 'https://www.bilibili.com',
              'referer': ?referer,
              'user-agent': BrowserUa.pc,
            },
    );
    final res = await biliHttp.post(
      hasAccessKey ? Api.coinVideo : Api.coinVideoWeb,
      data: {
        'aid': aid.toString(),
        'multiply': multiply.toString(),
        'select_like': selectLike.toString(),
        'avtype': avtype.toString(),
        if (upid != null) 'upid': upid.toString(),
        if (!hasAccessKey) 'csrf': activeAccounts.main.csrf,
      },
      options: options,
    );
    return res.acknowledge();
  }

  // 一键三连 pgc
  static Future<LoadingState<PgcTriple>> pgcTriple({
    required Object epId,
    Object? seasonId,
  }) async {
    final res = await biliHttp.post(
      Api.pgcTriple,
      data: {'ep_id': epId, 'csrf': activeAccounts.main.csrf},
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {
          'origin': 'https://www.bilibili.com',
          'referer':
              'https://www.bilibili.com/bangumi/play/${seasonId == null ? "ep$epId" : "ss$seasonId"}',
          'user-agent': BrowserUa.pc,
        },
      ),
    );
    return res.payload(PgcTriple.fromJson);
  }

  // 一键三连
  static Future<LoadingState<UgcTriple>> ugcTriple({
    required String bvid,
  }) async {
    final res = await biliHttp.post(
      Api.ugcTriple,
      data: {
        'aid': IdUtils.bv2av(bvid),
        'eab_x': 2,
        'ramval': 0,
        'source': 'web_normal',
        'ga': 1,
        'csrf': activeAccounts.main.csrf,
        'spmid': '333.788.0.0',
        'statistics': '{"appId":100,"platform":5}',
      },
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {
          'origin': 'https://www.bilibili.com',
          'referer': 'https://www.bilibili.com/video/$bvid',
          'user-agent': BrowserUa.pc,
        },
      ),
    );
    return res.payload(UgcTriple.fromJson);
  }

  // （取消）点赞
  static Future<LoadingState<String>> likeVideo({
    required String bvid,
    required bool type,
  }) async {
    final hasAccessKey = !activeAccounts.main.accessKey.isNullOrEmpty;
    final options = Options(
      contentType: Headers.formUrlEncodedContentType,
      headers: hasAccessKey
          ? null
          : {
              'origin': 'https://www.bilibili.com',
              'referer': 'https://www.bilibili.com/video/$bvid',
              'user-agent': BrowserUa.pc,
            },
    );
    final res = await biliHttp.post(
      hasAccessKey ? Api.likeVideo : Api.likeVideoWeb,
      data: hasAccessKey
          ? {'aid': IdUtils.bv2av(bvid).toString(), 'like': type ? '0' : '1'}
          : {
              'aid': IdUtils.bv2av(bvid).toString(),
              'like': type ? '1' : '2',
              'csrf': activeAccounts.main.csrf,
            },
      options: options,
    );
    return res.mapEnvelope(
      (body) => body['data']?['toast'] as String? ?? '点赞成功',
    );
  }

  // （取消）点踩
  static Future<LoadingState<void>> dislikeVideo({
    required String bvid,
    required bool type,
  }) async {
    if (activeAccounts.main.accessKey.isNullOrEmpty) {
      return const Failure('请退出账号后重新登录');
    }
    final res = await biliHttp.post(
      Api.dislikeVideo,
      data: {
        'aid': IdUtils.bv2av(bvid).toString(),
        'dislike': type ? '0' : '1',
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    if (res.data case final String message) return Failure(message);
    return res.acknowledge();
  }

  // 推送不感兴趣反馈
  static Future<LoadingState<void>> feedDislike({
    required String goto,
    required int id,
    int? reasonId,
    int? feedbackId,
  }) async {
    if (activeAccounts.get(AccountType.recommend).accessKey.isNullOrEmpty) {
      return const Failure('请退出账号后重新登录');
    }
    assert((reasonId != null) ^ (feedbackId != null));
    final res = await biliHttp.get(
      Api.feedDislike,
      queryParameters: {
        'goto': goto,
        'id': id,
        'reason_id': ?reasonId,
        'feedback_id': ?feedbackId,
        'build': 1,
        'mobi_app': 'android',
      },
    );
    return res.acknowledge();
  }

  // 推送不感兴趣取消
  static Future<LoadingState<void>> feedDislikeCancel({
    required String goto,
    required int id,
    int? reasonId,
    int? feedbackId,
  }) async {
    if (activeAccounts.get(AccountType.recommend).accessKey.isNullOrEmpty) {
      return const Failure('请退出账号后重新登录');
    }
    final res = await biliHttp.get(
      Api.feedDislikeCancel,
      queryParameters: {
        'goto': goto,
        'id': id,
        'reason_id': ?reasonId,
        'feedback_id': ?feedbackId,
        'build': 1,
        'mobi_app': 'android',
      },
    );
    return res.acknowledge();
  }

  static Future<void> roomEntryAction({required Object roomId}) {
    return biliHttp.post(
      Api.roomEntryAction,
      queryParameters: {'csrf': activeAccounts.heartbeat.csrf},
      data: {'room_id': roomId, 'platform': 'pc'},
    );
  }

  static Future<void> historyReport({
    required Object aid,
    required Object type,
  }) {
    return biliHttp.post(
      Api.historyReport,
      data: {'aid': aid, 'type': type, 'csrf': activeAccounts.heartbeat.csrf},
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
  }

  // 视频播放进度
  static Future<void> heartBeat({
    Object? aid,
    Object? bvid,
    required Object cid,
    required Object progress,
    Object? epid,
    Object? seasonId,
    Object? subType,
    required VideoType videoType,
  }) {
    final isPugv = videoType == VideoType.pugv;
    return biliHttp.post(
      Api.heartBeat,
      data: {
        if (isPugv) 'aid': ?aid else 'bvid': ?bvid,
        'cid': cid,
        'epid': ?epid,
        'sid': ?seasonId,
        'type': videoType.type,
        'sub_type': ?subType,
        'played_time': progress,
        'csrf': activeAccounts.heartbeat.csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
  }

  static Future<void> medialistHistory({
    required int desc,
    required Object oid,
    required Object upperMid,
  }) {
    return biliHttp.post(
      Api.mediaListHistory,
      data: {
        'desc': desc,
        'oid': oid,
        'upper_mid': upperMid,
        'csrf': activeAccounts.heartbeat.csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
  }

  // 添加追番
  static Future<LoadingState<String>> pgcAdd({int? seasonId}) async {
    final res = await biliHttp.post(
      Api.pgcAdd,
      data: {'season_id': seasonId, 'csrf': activeAccounts.main.csrf},
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.mapEnvelope((body) => body['result']['toast'] as String);
  }

  // 取消追番
  static Future<LoadingState<String>> pgcDel({int? seasonId}) async {
    final res = await biliHttp.post(
      Api.pgcDel,
      data: {'season_id': seasonId, 'csrf': activeAccounts.main.csrf},
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.mapEnvelope((body) => body['result']['toast'] as String);
  }

  static Future<LoadingState<String>> pgcUpdate({
    required String seasonId,
    required int status,
  }) async {
    final res = await biliHttp.post(
      Api.pgcUpdate,
      data: {
        'season_id': seasonId,
        'status': status,
        'csrf': activeAccounts.main.csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.mapEnvelope((body) => body['result']['toast'] as String);
  }

  // 查看视频同时在看人数
  static Future<LoadingState<String>> onlineTotal({
    int? aid,
    String? bvid,
    required int cid,
  }) async {
    assert(aid != null || bvid != null);
    final res = await biliHttp.get(
      Api.onlineTotal,
      queryParameters: {'aid': aid, 'bvid': bvid, 'cid': cid},
    );
    return res.mapEnvelope((body) => body['data']['total'] as String);
  }

  static Future<LoadingState<AiConclusionData>> aiConclusion({
    required String bvid,
    required int cid,
    int? upMid,
  }) async {
    final params = await WbiSign.makSign({
      'bvid': bvid,
      'cid': cid,
      'up_mid': ?upMid,
    });
    final res = await biliHttp.get(Api.aiConclusion, queryParameters: params);
    return res.mapEnvelope((body) {
      final int? dataCode = body['data']?['code'] as int?;
      if (dataCode != 0) throw Failure(null, code: dataCode);
      return AiConclusionData.fromJson(body['data'] as Map<String, dynamic>);
    });
  }

  static Future<LoadingState<PlayInfoData>> playInfo({
    String? aid,
    String? bvid,
    required int cid,
    Object? seasonId,
    Object? epId,
    CancelToken? cancelToken,
  }) async {
    assert(aid != null || bvid != null);
    final res = await biliHttp.get(
      Api.playInfo,
      queryParameters: await WbiSign.makSign({
        'aid': ?aid,
        'bvid': ?bvid,
        'cid': cid,
        'season_id': ?seasonId,
        'ep_id': ?epId,
      }),
      cancelToken: cancelToken,
    );
    return res.payload(PlayInfoData.fromJson);
  }

  static Future<LoadingState<VideoNoteData>> getVideoNoteList({
    dynamic oid,
    dynamic uperMid,
    required int page,
  }) async {
    final res = await biliHttp.get(
      Api.archiveNoteList,
      queryParameters: {
        'csrf': activeAccounts.main.csrf,
        'oid': oid,
        'oid_type': 0,
        'pn': page,
        'ps': 10,
        'uper_mid': ?uperMid,
      },
    );
    return res.payload(VideoNoteData.fromJson);
  }

  static Future<LoadingState<List<PopularSeriesListItem>?>>
  popularSeriesList() async {
    final res = await biliHttp.get(
      Api.popularSeriesList,
      queryParameters: await WbiSign.makSign({'web_location': 333.934}),
      options: Options(
        headers: const {
          'user-agent': BrowserUa.pc,
          'origin': HttpString.baseUrl,
          'referer': 'https://www.bilibili.com/v/popular/weekly',
        },
      ),
    );
    return res.mapEnvelope(
      (body) => (body['data']?['list'] as List<dynamic>?)
          ?.map(
            (e) => PopularSeriesListItem.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  static Future<LoadingState<PopularSeriesOneData>> popularSeriesOne({
    required int number,
  }) async {
    final res = await biliHttp.get(
      Api.popularSeriesOne,
      queryParameters: await WbiSign.makSign({
        'number': number,
        'web_location': 333.934,
      }),
      options: Options(
        headers: {
          'user-agent': BrowserUa.pc,
          'origin': HttpString.baseUrl,
          'referer': 'https://www.bilibili.com/v/popular/weekly?num=$number',
        },
      ),
    );
    return res.payload(PopularSeriesOneData.fromJson);
  }

  static Future<LoadingState<PopularPreciousData>> popularPrecious({
    required int page,
  }) async {
    final res = await biliHttp.get(
      Api.popularPrecious,
      queryParameters: await WbiSign.makSign({
        'page_size': 100,
        'page': page,
        'web_location': 333.934,
      }),
      options: Options(
        headers: const {
          'user-agent': BrowserUa.pc,
          'origin': HttpString.baseUrl,
          'referer': 'https://www.bilibili.com/v/popular/history',
        },
      ),
    );
    return res.payload(PopularPreciousData.fromJson);
  }

  static Future<LoadingState<PlayUrlModel>> tvPlayUrl({
    CancelToken? cancelToken,
    required int cid,
    required int objectId, // aid, epid
    required int playurlType, // ugc 1, pgc 2
    int? qn,
  }) async {
    final accessKey = activeAccounts.get(AccountType.video).accessKey;
    final params = {
      'access_key': ?accessKey,
      'actionKey': 'appkey',
      'cid': cid,
      'fourk': 1,
      'is_proj': 1,
      'mobile_access_key': ?accessKey,
      'object_id': objectId,
      'mobi_app': 'android',
      'platform': 'android',
      'playurl_type': playurlType,
      'protocol': 0,
      'qn': qn ?? 80,
    };
    AppSign.appSign(params);
    final res = await biliHttp.get(
      Api.tvPlayUrl,
      queryParameters: params,
      cancelToken: cancelToken,
    );
    return res.payload(PlayUrlModel.fromJson);
  }

  static Future<LoadingState<VideoShotData>> videoshot({
    required String bvid,
    required int cid,
  }) async {
    final res = await biliHttp.get(
      Api.videoshot,
      queryParameters: {
        // 'aid': IdUtils.bv2av(_bvid),
        'bvid': bvid,
        'cid': cid,
        'index': 1,
      },
      options: Options(
        headers: {
          'user-agent': BrowserUa.pc,
          'referer': 'https://www.bilibili.com/video/$bvid',
        },
      ),
    );
    return res.payload(VideoShotData.fromJson);
  }
}
