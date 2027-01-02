import 'package:protobuf/protobuf.dart' show PbMap;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/http/msg.dart';

enum InboxAction { pin, unpin, mute, unmute, acknowledge, remove }

enum InboxBulk { read, delete }

typedef InboxPage = ({
  List<Session> sessions,
  PaginationParams pagination,
  List<ThreeDotItem> menu,
  List<ThreeDotItem> outside,
});

abstract interface class InboxSource {
  bool get current;
  Future<LoadingState<InboxPage>> load(
    SessionPageType type,
    PbMap<int, Offset>? offsets,
  );
  Future<LoadingState<void>> change(SessionId id, InboxAction action);
  Future<LoadingState<void>> bulk(SessionPageType type, InboxBulk action);
}

final class InboxRequests implements InboxSource {
  final _session = activeAccounts.captureMain();
  @override
  bool get current => _session.current;
  @override
  Future<LoadingState<InboxPage>> load(
    SessionPageType type,
    PbMap<int, Offset>? offsets,
  ) async {
    if (type == SessionPageType.SESSION_PAGE_TYPE_HOME) {
      final result = await ImGrpc.sessionMain(offset: offsets);
      return result.mapSuccess(
        (value) => (
          sessions: value.sessions,
          pagination: value.paginationParams,
          menu: value.threeDotItems,
          outside: value.outsideItem,
        ),
      );
    }
    final result = await ImGrpc.sessionSecondary(
      pageType: type,
      offset: offsets,
    );
    return result.mapSuccess(
      (value) => (
        sessions: value.sessions,
        pagination: value.paginationParams,
        menu: value.threeDotItems,
        outside: value.outsideItem,
      ),
    );
  }

  @override
  Future<LoadingState<void>> bulk(SessionPageType type, InboxBulk action) =>
      switch (action) {
        .read => ImGrpc.clearUnread(pageType: type),
        .delete => ImGrpc.deleteSessionList(pageType: type),
      };

  @override
  Future<LoadingState<void>> change(SessionId id, InboxAction action) async {
    if (action == InboxAction.pin) return ImGrpc.pinSession(sessionId: id);
    if (action == InboxAction.unpin) return ImGrpc.unpinSession(sessionId: id);
    if (!id.privateId.hasTalkerUid()) {
      return const Failure(null, kind: FailureKind.malformed);
    }
    final uid = id.privateId.talkerUid;
    if (action == InboxAction.remove) return MsgHttp.removeMsg(uid.toInt());
    if (action == InboxAction.mute || action == InboxAction.unmute) {
      return MsgHttp.setMsgDnd(
        uid: _session.account.mid,
        setting: action == InboxAction.mute ? 1 : 0,
        dndUid: uid.toInt(),
      );
    }
    final detail = await ImGrpc.sessionDetail(talkerId: uid, sessionType: 1);
    if (!current) return const Failure(null, kind: FailureKind.cancelled);
    if (detail case Success(:final response)) {
      return MsgHttp.ackSessionMsg(
        talkerId: uid.toInt(),
        ackSeqno: response.ackSeqno.toInt(),
      );
    }
    return detail;
  }
}
