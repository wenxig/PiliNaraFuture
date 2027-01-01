import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';
import 'package:mime/mime.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/grpc/bilibili/im/interfaces/v1.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/im/type.pb.dart';
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/observability/report.dart';

typedef OutgoingMessage = ({MsgType type, String body});

abstract interface class ThreadSource {
  bool get current;
  int? get sender;
  Future<LoadingState<RspSessionMsg>> read(Int64? before);
  Future<LoadingState<void>> acknowledge(Int64 sequence);
  Future<LoadingState<OutgoingMessage>> photo(String path, CancelToken token);
  Future<LoadingState<void>> post(int receiver, OutgoingMessage message);
  Future<LoadingState<void>> report(Msg row, int reason, String description);
}

final class ThreadRequests implements ThreadSource {
  ThreadRequests(this.talkerId);
  final int talkerId;
  final _session = activeAccounts.captureMain();

  @override
  bool get current => _session.current;

  @override
  int? get sender => _session.account.isLogin ? _session.account.mid : null;

  @override
  Future<LoadingState<RspSessionMsg>> read(Int64? before) =>
      ImGrpc.syncFetchSessionMsgs(
        talkerId: talkerId,
        beginSeqno: before == null ? null : Int64.ZERO,
        endSeqno: before,
      );

  @override
  Future<LoadingState<void>> acknowledge(Int64 sequence) =>
      MsgHttp.ackSessionMsg(talkerId: talkerId, ackSeqno: sequence.toInt());

  @override
  Future<LoadingState<OutgoingMessage>> photo(
    String path,
    CancelToken token,
  ) async {
    final result = await observeLoad(
      Operation.imageUpload,
      () => MsgHttp.uploadBfs(path: path, biz: 'im', cancelToken: token),
    );
    return result.mapSuccess(
      (value) => (
        type: MsgType.EN_MSG_TYPE_PIC,
        body: jsonEncode({
          'url': value.imageUrl,
          'height': value.imageHeight,
          'width': value.imageWidth,
          'imageType':
              lookupMimeType(path)?.split('/').elementAtOrNull(1) ?? 'jpg',
          'original': 1,
          'size': value.imgSize,
        }),
      ),
    );
  }

  @override
  Future<LoadingState<void>> post(int receiver, OutgoingMessage message) async {
    final result = await ImGrpc.sendMsg(
      senderUid: _session.account.mid,
      receiverId: receiver,
      content: message.body,
      msgType: message.type,
    );
    return result.mapSuccess((_) {});
  }

  @override
  Future<LoadingState<void>> report(Msg row, int reason, String description) =>
      MsgHttp.imMsgReport(
        accusedUid: row.senderUid.toInt(),
        reasonType: reason,
        reasonDesc: description,
        comment: {'group_id': 0, 'msg_key': row.msgKey.toString()},
        extra: {"msg_keys": <String>[]},
      );
}
