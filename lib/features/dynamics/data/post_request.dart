import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/dynamics/domain/post_payload.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/utils/wbi_sign.dart';

Future<LoadingState<Object?>> sendPost(PostPayload post) async {
  final actor = activeAccounts.main;
  final uploadId = ClientIds.dynamicRequestId(post.uploadOwner(actor.mid));
  final data = post.encode(uploadId);
  final options = Options(
    contentType: post.editing ? Headers.jsonContentType : null,
    extra: {'account': actor},
  );
  if (post.editing) {
    final parameters = await WbiSign.makSign({
      'platform': 'web',
      'csrf': actor.csrf,
      'x-bili-device-req-json':
          '{"platform":"web","device":"pc","spmid":"333.1368"}',
      'w_dyn_req.upload_id': uploadId,
      'w_dyn_req.meta':
          '{"app_meta":{"from":"create.dynamic.web","mobi_app":"web"}}',
    });
    if (!identical(actor, activeAccounts.main)) {
      return const Failure(null, kind: FailureKind.cancelled);
    }
    final res = await biliHttp.post(
      Api.editDyn,
      queryParameters: parameters,
      data: data,
      options: options,
    );
    return res.acknowledge().mapSuccess((_) => null);
  }
  final res = await biliHttp.post(
    Api.createDynamic,
    queryParameters: {
      'platform': 'web',
      'csrf': actor.csrf,
      'x-bili-device-req-json': '{"platform": "web", "device": "pc"}',
      'x-bili-web-req-json': '{"spm_id": "333.999"}',
    },
    data: data,
    options: options,
  );
  // Acknowledgements without an ID still represent successful writes.
  return res.mapEnvelope(
    (body) => switch (body['data']) {
      {'dyn_id': final Object id} => id,
      _ => null,
    },
  );
}
