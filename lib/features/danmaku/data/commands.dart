import 'package:dio/dio.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';

Future<List<CommandDm>> fetchFeaturedCommands(
  int aid,
  int cid,
  CancelToken token,
) async {
  final response = await biliHttp.get(
    Api.danmakuView,
    queryParameters: {'type': 1, 'pid': aid, 'oid': cid},
    options: Options(
      responseType: ResponseType.bytes,
      extra: {'account': activeAccounts.main},
    ),
    cancelToken: token,
  );
  return DmWebViewReply.fromBuffer(response.data as List<int>).commandDms;
}
