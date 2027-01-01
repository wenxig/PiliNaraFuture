import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/response.dart';

abstract final class ValidateHttp {
  static Future<LoadingState<Map<String, dynamic>?>> gaiaVgateRegister(
    String vVoucher,
  ) async {
    final res = await biliHttp.post(
      Api.gaiaVgateRegister,
      queryParameters: {
        if (activeAccounts.main.isLogin) 'csrf': activeAccounts.main.csrf,
      },
      data: {
        'v_voucher': vVoucher,
      },
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
      ),
    );
    return res.mapEnvelope((body) => body['data']);
  }

  static Future<LoadingState<Map<String, dynamic>?>> gaiaVgateValidate({
    required dynamic challenge,
    required dynamic seccode,
    required dynamic token,
    required dynamic validate,
  }) async {
    final res = await biliHttp.post(
      Api.gaiaVgateValidate,
      queryParameters: {
        if (activeAccounts.main.isLogin) 'csrf': activeAccounts.main.csrf,
      },
      data: {
        'challenge': challenge,
        'seccode': seccode,
        'token': token,
        'validate': validate,
      },
    );
    return res.mapEnvelope((body) => body['data']);
  }
}
