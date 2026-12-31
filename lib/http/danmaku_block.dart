import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/init.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/user/danmaku_block.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:dio/dio.dart';

abstract final class DanmakuFilterHttp {
  static Future<LoadingState<DanmakuBlockDataModel>> danmakuFilter() async {
    final res = await Request().get(Api.danmakuFilter);
    return res.payload(DanmakuBlockDataModel.fromJson);
  }

  static Future<LoadingState<void>> danmakuFilterDel({required int ids}) async {
    final res = await Request().post(
      Api.danmakuFilterDel,
      data: {
        'ids': ids,
        'csrf': activeAccounts.main.csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  static Future<LoadingState<SimpleRule>> danmakuFilterAdd({
    required String filter,
    required int type,
  }) async {
    final res = await Request().post(
      Api.danmakuFilterAdd,
      data: {
        'type': type,
        'filter': filter,
        'csrf': activeAccounts.main.csrf,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.payload(SimpleRule.fromJson);
  }
}
