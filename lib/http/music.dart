import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models_new/music/bgm_detail.dart';
import 'package:pilinarafuture/models_new/music/bgm_recommend_list.dart';
import 'package:pilinarafuture/utils/wbi_sign.dart';

abstract final class MusicHttp {
  static Future<LoadingState<MusicDetail>> bgmDetail(
    String musicId, {
    CancelToken? cancelToken,
  }) async {
    final res = await biliHttp.get(
      Api.bgmDetail,
      cancelToken: cancelToken,
      queryParameters: await WbiSign.makSign({
        'music_id': musicId,
        'relation_from': 'bgm_page',
      }),
    );
    return res.payload(MusicDetail.fromJson);
  }

  static Future<LoadingState<void>> wishUpdate(
    String musicId,
    bool hasLike,
  ) async {
    final actor = activeAccounts.main;
    final res = await biliHttp.post(
      Api.wishUpdate,
      data: {
        'music_id': musicId,
        'state': hasLike ? 2 : 1,
        'csrf': actor.csrf,
      },
      options: Options(
        extra: {'account': actor},
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<List<BgmRecommend>?>> bgmRecommend(
    String musicId,
  ) async {
    final res = await biliHttp.get(
      Api.bgmRecommend,
      queryParameters: {
        'music_id': musicId,
      },
    );
    return res.mapEnvelope(
      (body) => (body['data']?['list'] as List?)
          ?.map((i) => BgmRecommend.fromJson(i as Map<String, dynamic>))
          .toList(),
    );
  }
}
