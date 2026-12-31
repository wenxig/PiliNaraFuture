import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/blacklist/data.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';

abstract final class BlackHttp {
  static Future<LoadingState<BlackListData>> blackList({
    required int pn,
    int ps = 50,
  }) async {
    final res = await biliHttp.get(
      Api.blackList,
      queryParameters: {
        'pn': pn,
        'ps': ps,
        're_version': 0,
        'jsonp': 'jsonp',
        'csrf': activeAccounts.main.csrf,
      },
    );
    return res.payload(BlackListData.fromJson);
  }
}
