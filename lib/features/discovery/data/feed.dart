import 'package:dio/dio.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/discovery/data/decoder.dart';
import 'package:pilinarafuture/features/discovery/data/preferences.dart';
import 'package:pilinarafuture/features/discovery/domain/pages.dart';
import 'package:pilinarafuture/features/discovery/domain/rules.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_rank/pgc_rank_item_model.dart';
import 'package:pilinarafuture/utils/wbi_sign.dart';

/// Keep the request contracts independent of the UI and share one policy
/// snapshot between all sources of the same recommendation batch.
abstract final class DiscoveryFeed {
  static Future<LoadingState<List<BaseRcmdVideoItemModel>>> source(
    RcmdSource source,
    int index,
    VideoRules rules,
    CancelToken token,
  ) => switch (source) {
    RcmdSource.app => app(freshIdx: index, rules: rules, token: token),
    RcmdSource.web => _web(freshIdx: index, ps: 20, rules: rules, token: token),
    RcmdSource.desktop => _web(
      freshIdx: index,
      ps: 30,
      desktop: true,
      rules: rules,
      token: token,
    ),
  };

  // 首页推荐视频
  //
  // [desktop] 为 true 时沿用同一个公开网页接口，改用哔哩哔哩官方 Windows
  // 客户端（Electron 版）首页实际发送的参数组合：plat=1、feed_version=V1、
  // fresh_type 表示操作类型（0 初次 / 3 刷新 / 4 加载更多）、x_num 与 y_num
  // 为可视网格的行列数、pc_wx_install 等标记。参数取自该客户端自身渲染层的
  // 请求代码，不涉及私有接口与设备指纹。
  static Future<LoadingState<List<RcmdVideoItemModel>>> _web({
    required int ps,
    required int freshIdx,
    required VideoRules rules,
    required CancelToken token,
    bool desktop = false,
  }) async {
    final Map<String, Object> params;
    if (desktop) {
      params = <String, Object>{
        'plat': 1,
        'feed_version': 'V1',
        'ps': ps,
        'fresh_idx': freshIdx,
        // 0 初次进入、3 下拉刷新、4 加载更多
        'fresh_type': freshIdx == 0 ? 0 : 4,
        'x_num': 3,
        'y_num': 4,
        'pc_wx_install': 0,
        'pc_wx_gm_install': 0,
      };
    } else {
      params = <String, Object>{
        'version': 1,
        'feed_version': 'V8',
        'homepage_ver': 1,
        'ps': ps,
        'fresh_idx': freshIdx,
        'brush': freshIdx,
        'fresh_type': 4,
      };
    }
    final res = await biliHttp.get(
      Api.recommendListWeb,
      cancelToken: token,
      queryParameters: await WbiSign.makSign(params),
    );
    return res.mapEnvelope(
      (body) => FeedDecoder(rules).web(body['data']['item'] as List<dynamic>),
    );
  }

  static Future<LoadingState<List<RcmdVideoItemAppModel>>> app({
    required int freshIdx,
    required VideoRules rules,
    required CancelToken token,
  }) async {
    final params = {
      'build': 8430300,
      'c_locale': 'zh_CN',
      'channel': 'master',
      'column': 2,
      'device': 'phone',
      'device_name': 'android',
      'device_type': 0,
      'disable_rcmd': 0,
      'flush': 8,
      'fnval': 976,
      'fnver': 0,
      'force_host': 2, //使用https
      'fourk': 1,
      'guidance': 1,
      'https_url_req': 1,
      'idx': freshIdx,
      'mobi_app': 'android_i',
      'network': 'wifi',
      'platform': 'android',
      'player_net': 1,
      'pull': freshIdx == 0 ? 'true' : 'false',
      'qn': 32,
      'recsys_mode': 0,
      's_locale': 'zh_CN',
      'splash_id': '',
      'statistics': Constants.statisticsApp,
      'voice_balance': 0,
    };
    final res = await biliHttp.get(
      Api.recommendListApp,
      cancelToken: token,
      queryParameters: params,
      options: Options(
        headers: {
          'buvid': activeAccounts.get(.recommend).buvid,
          'fp_local': '1111111111111111111111111111111111111111111111111111111111111111',
          'fp_remote': '1111111111111111111111111111111111111111111111111111111111111111',
          'session_id': '11111111',
          'env': 'prod',
          'app-key': 'android_hd',
          'User-Agent': Constants.userAgent,
          'x-bili-trace-id': Constants.traceId,
          'x-bili-aurora-eid': '',
          'x-bili-aurora-zone': '',
          'bili-http-engine': 'cronet',
        },
      ),
    );

    return res.mapEnvelope(
      (body) => FeedDecoder(rules).app(body['data']['items'] as List<dynamic>),
    );
  }

  // 最热视频
  static Future<LoadingState<HotVideoListData>> popular({
    required CancelToken? token,
    required int pn,
    required int ps,
  }) async {
    final res = await biliHttp.get(
      Api.hotList,
      cancelToken: token,
      queryParameters: {'pn': pn, 'ps': ps},
    );
    return res.mapEnvelope(
      (body) => FeedDecoder(discoveryPreferences.rules).popular(
        body['data'] as Map<String, dynamic>?,
        full: discoveryPreferences.filterPopular,
      ),
    );
  }

  // 相关视频
  static Future<LoadingState<List<HotVideoItemModel>?>> related({
    required CancelToken? token,
    required String bvid,
  }) async {
    final res = await biliHttp.get(
      Api.relatedList,
      cancelToken: token,
      queryParameters: {'bvid': bvid},
    );
    return res.mapEnvelope(
      (body) => FeedDecoder(discoveryPreferences.rules).related(
        body['data'] as List<dynamic>?,
        full: discoveryPreferences.filterRelated,
      ),
    );
  }

  // 视频排行
  static Future<LoadingState<List<RankEntry>>> ranking(
    int rid,
    CancelToken? token,
  ) async {
    final res = await biliHttp.get(
      Api.getRankApi,
      cancelToken: token,
      queryParameters: await WbiSign.makSign({'rid': rid, 'type': 'all'}),
    );
    return res.mapEnvelope(
      (body) => FeedDecoder(discoveryPreferences.rules).ranking(
        body['data']['list'] as List<dynamic>,
        full: discoveryPreferences.filterRank,
      ),
    );
  }

  static List<RankEntry>? _pgcRankItems(Map<String, dynamic>? value) {
    final items = value?['list'] as List?;
    if (items == null) return null;
    final rules = discoveryPreferences.filterRank
        ? discoveryPreferences.rules
        : null;
    return [
      for (final item in items)
        if (rules == null || rules.acceptsTitle(item['title'] as String? ?? ''))
          RankedSeries(PgcRankItemModel.fromJson(item as Map<String, dynamic>)),
    ];
  }

  // pgc 排行
  static Future<LoadingState<List<RankEntry>?>> pgcRankList({
    required CancelToken? token,
    int day = 3,
    required int seasonType,
  }) async {
    final res = await biliHttp.get(
      Api.pgcRank,
      cancelToken: token,
      queryParameters: await WbiSign.makSign({
        'day': day,
        'season_type': seasonType,
      }),
    );
    return res.payload(_pgcRankItems, field: 'result');
  }

  // pgc season 排行
  static Future<LoadingState<List<RankEntry>?>> pgcSeasonRankList({
    required CancelToken? token,
    int day = 3,
    required int seasonType,
  }) async {
    final res = await biliHttp.get(
      Api.pgcSeasonRank,
      cancelToken: token,
      queryParameters: await WbiSign.makSign({
        'day': day,
        'season_type': seasonType,
      }),
    );
    return res.payload(_pgcRankItems, field: 'data');
  }
}
