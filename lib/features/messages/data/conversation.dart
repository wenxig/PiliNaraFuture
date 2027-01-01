import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/messages/application/conversation.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/models_new/msg/im_user_infos/datum.dart';

final class ConversationRequests implements ConversationSource {
  ConversationRequests(this.talkerUid);
  final int talkerUid;
  final _session = activeAccounts.captureMain();
  late final _id = SessionId(privateId: PrivateId(talkerUid: Int64(talkerUid)));

  @override
  bool get current => _session.current;
  @override
  Future<LoadingState<List<ImUserInfosData>?>> user() =>
      MsgHttp.imUserInfos(uids: talkerUid.toString());

  @override
  Future<LoadingState<ConversationAccess>> access() async {
    final result = await MsgHttp.getSessionSs(talkerUid: talkerUid);
    return result.mapSuccess(
      (value) => (
        push: value.showPushSetting == 1 ? value.pushSetting == 0 : null,
        blocked: value.followStatus == 128,
      ),
    );
  }

  @override
  Future<LoadingState<bool?>> pin() async {
    final result = await ImGrpc.sessionUpdate(sessionId: _id);
    return result.mapSuccess((value) => value.session.isPinned);
  }

  @override
  Future<LoadingState<bool?>> mute() async {
    final result = await MsgHttp.getMsgDnd(uidsStr: talkerUid);
    return result.mapSuccess(
      (value) =>
          value == null || value.isEmpty ? null : value.first.setting == 1,
    );
  }

  @override
  Future<LoadingState<void>> update(
    ConversationOption option,
    bool enabled,
  ) => switch (option) {
    .push => MsgHttp.setPushSs(setting: enabled ? 0 : 1, talkerUid: talkerUid),
    .block => activeRelationships.change(
      talkerUid,
      enabled ? .block : .unblock,
    ),
    .pin =>
      enabled
          ? ImGrpc.pinSession(sessionId: _id)
          : ImGrpc.unpinSession(sessionId: _id),
    .mute => MsgHttp.setMsgDnd(
      uid: _session.account.mid,
      setting: enabled ? 1 : 0,
      dndUid: talkerUid,
    ),
  };
}
