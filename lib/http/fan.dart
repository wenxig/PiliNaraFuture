import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/error_msg.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/follow/data.dart';

abstract final class FanHttp {
  static Future<LoadingState<FollowData>> fans({
    int? vmid,
    int? pn,
    int ps = 20,
    String? orderType,
  }) async {
    final res = await biliHttp.get(
      Api.fans,
      queryParameters: {
        'vmid': vmid,
        'pn': pn,
        'ps': ps,
        'order': 'desc',
        'order_type': orderType,
      },
    );
    return res.payload(FollowData.fromJson, messages: errorMsg);
  }
}
