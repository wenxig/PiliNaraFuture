import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/data/archive.dart';
import 'package:pilinarafuture/features/replies/data/posted_reply.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/executor.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';

final replyCommands = ReplyCommands(
  biliHttp,
  savedReplies,
  csrf: () => activeAccounts.main.csrf,
);

final class ReplyCommands {
  const ReplyCommands(this._http, this._archive, {required this._csrf});
  final RequestExecutor _http;
  final ReplyArchive _archive;
  final String Function() _csrf;

  // Once the server acknowledged a write, a local cache error must not
  // invite a second submission. Measure the failure without storing content.
  Future<void> _record(Future<void> Function() work) async {
    try {
      await appPerformance.measure(Operation.replyArchive, work);
    } catch (_) {
      // The server is authoritative for the mutation.
    }
  }

  Future<LoadingState<ReplyInfo?>> post({
    required int type,
    required int oid,
    required String message,
    int? root,
    int? parent,
    List<Object?>? pictures,
    bool syncToDynamic = false,
    Map<String, int>? atNameToMid,
  }) async {
    final data = {
      'type': type,
      'oid': oid,
      if (root != null && root != 0) 'root': root,
      if (parent != null && parent != 0) 'parent': parent,
      'message': message,
      if (atNameToMid?.isNotEmpty == true)
        'at_name_to_mid': jsonEncode(atNameToMid), // {"name":uid}
      if (pictures != null) 'pictures': jsonEncode(pictures),
      if (syncToDynamic) 'sync_to_dynamic': 1,
      'csrf': _csrf(),
    };
    final res = await _http.post(
      Api.replyAdd,
      data: data,
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    if (res.failure case final problem?) return problem;
    ReplyInfo? reply;
    await _record(() async {
      final posted = postedReply(
        res.data['data']['reply'] as Map<String, dynamic>,
      );
      reply = posted;
      await _archive.save(posted);
    });
    return Success(reply);
  }

  Future<LoadingState<void>> setPinned({
    required Object oid,
    required Object type,
    required Object rpid,
    required bool pinned,
  }) async {
    final res = await _http.post(
      Api.replyTop,
      data: {
        'oid': oid,
        'type': type,
        'rpid': rpid,
        'action': pinned ? 1 : 0,
        'csrf': _csrf(),
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    return res.acknowledge();
  }

  Future<LoadingState<void>> report({
    required Object rpid,
    required Object oid,
    required int reasonType,
    bool banUid = true,
    String? reasonDesc,
  }) async {
    final res = await _http.post(
      Api.replyReport,
      data: {
        'add_blacklist': banUid,
        'csrf': _csrf(),
        'gaia_source': 'main_h5',
        'oid': oid,
        'platform': 'android',
        'reason': reasonType,
        'rpid': rpid,
        'scene': 'main',
        'type': 1,
        'content': ?reasonDesc,
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );

    return res.acknowledge();
  }

  Future<LoadingState<void>> remove({
    required int type, //replyType
    required int oid,
    required int rpid,
  }) async {
    final res = await _http.post(
      Api.replyDel,
      data: {
        'type': type, //type.index
        'oid': oid,
        'rpid': rpid,
        'csrf': _csrf(),
      },
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    if (res.failure case final problem?) {
      return problem.kind == FailureKind.business
          ? Failure(tr('http.reply.signIn'), code: problem.code)
          : problem;
    }
    await _record(() => _archive.remove(rpid.toString()));
    return const Success(null);
  }
}
