import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/transport/executor.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/http/transport/shared_reads.dart';
import 'package:pilinarafuture/models_new/pagelist/page_item.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

/// The pagelist endpoint returns every part of a video. Share its wire data,
/// then only parse the dimension and CID each caller actually requested.
final class VideoParts {
  VideoParts(this._client, {required this._account});

  final RequestExecutor _client;
  final Account Function() _account;
  final _reads = SharedReads<(Object?, Object?), List<Object?>>(parallelism: 4);

  Future<LoadingState<PageItem?>> lookup({
    Object? aid,
    Object? bvid,
    int? part,
    int? cid,
    CancelToken? cancelToken,
  }) async {
    final account = _account();
    final result = await _reads.read(account, (aid, bvid), (token) async {
      final res = await _client.get(
        Api.ab2c,
        queryParameters: {'aid': ?aid, 'bvid': ?bvid},
        options: Options(extra: {'account': account}),
        cancelToken: token,
      );
      return res.payload((List<Object?>? parts) => parts ?? const []);
    }, cancelToken: cancelToken);
    if (result case final Failure error) return error;
    if (!identical(_account(), account)) {
      return const Failure(null, kind: FailureKind.cancelled);
    }
    return decodePayload(() {
      final parts = result.data;
      if (parts.isEmpty) return null;
      final index = part != null
          ? part - 1
          : cid == null
          ? 0
          : parts.indexWhere((e) => e is Map && e['cid'] == cid);
      if (index < 0 || index >= parts.length) return null;
      final item = parts[index] as Map<String, dynamic>;
      if (cid != null && item['cid'] != cid) return null;
      return PageItem.fromJson(item);
    });
  }
}
