import 'dart:async';
import 'dart:convert';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/grpc/bilibili/im/interfaces/v1.pb.dart'
    show EmotionInfo, RspSessionMsg;
import 'package:pilinarafuture/grpc/bilibili/im/type.pb.dart' show Msg, MsgType;
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/routes/_session/whisper-detail/input.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

class WhisperDetailController extends CommonListController<RspSessionMsg, Msg> {
  late final account = activeAccounts.main;

  WhisperDetailController(Conversation input)
    : talkerId = input.talkerId,
      name = input.name,
      face = input.face,
      mid = input.mid,
      isLive = input.isLive;

  final int talkerId;
  final String name;
  final String? face;
  final int? mid;
  final bool isLive;

  Int64? msgSeqno;

  //表情转换图片规则
  List<EmotionInfo>? eInfos;

  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<RspSessionMsg> response) {
    List<Msg> msgs = response.response.messages;
    if (msgs.isNotEmpty) {
      msgSeqno = msgs.last.msgSeqno;
      if (msgs.length == 1 &&
          msgs.last.msgType == 18 &&
          msgs.last.msgSource == 18) {
        //{content: [{"text":"对方主动回复或关注你前，最多发送1条消息","color_day":"#9499A0","color_nig":"#9499A0"}]}
      } else {
        ackSessionMsg(msgs.last.msgSeqno.toInt());
      }
      msgs.removeWhere((e) => e.msgType == MsgType.EN_MSG_TYPE_DRAW_BACK.value);
      eInfos ??= <EmotionInfo>[];
      eInfos!.addAll(response.response.eInfos);
    }
    return false;
  }

  // 消息标记已读
  Future<void> ackSessionMsg(int msgSeqno) async {
    final res = await MsgHttp.ackSessionMsg(
      talkerId: talkerId,
      ackSeqno: msgSeqno,
    );
    if (!res.isSuccess) {
      res.toast();
    }
  }

  final sending = signal(false);
  Future<void> sendMsg({
    String? message,
    Map? picMsg,
    VoidCallback? onClearText,
    MsgType? msgType,
    int? index,
  }) async {
    assert((message != null) ^ (picMsg != null));
    if (sending.value) return;
    sending.value = true;
    try {
      feedBack();
      SmartDialog.dismiss();
      if (!account.isLogin) {
        SmartDialog.showToast(
          tr('pages.whisper_detail.controller.showtoast_48144f96'),
        );
        return;
      }
      final res = await ImGrpc.sendMsg(
        senderUid: account.mid,
        receiverId: mid!,
        content: msgType == .EN_MSG_TYPE_DRAW_BACK
            ? message!
            : jsonEncode(picMsg ?? {"content": message!}),
        msgType:
            msgType ?? (picMsg != null ? .EN_MSG_TYPE_PIC : .EN_MSG_TYPE_TEXT),
      );
      SmartDialog.dismiss();
      if (res.isSuccess) {
        if (msgType == .EN_MSG_TYPE_DRAW_BACK) {
          loadingState
            ..value.data![index!].msgStatus = 1
            ..notifyMutation();
          SmartDialog.showToast(
            tr('pages.whisper_detail.controller.showtoast_80784c04'),
          );
        } else {
          onRefresh();
          onClearText?.call();
          SmartDialog.showToast(
            tr('pages.whisper_detail.controller.showtoast_34c680fe'),
          );
        }
      } else {
        res.toast();
      }
    } finally {
      sending.value = false;
    }
  }

  @override
  List<Msg>? getDataList(RspSessionMsg response) {
    if (response.hasMore == 0) {
      isEnd = true;
    }
    return response.messages;
  }

  @override
  Future<void> onRefresh() {
    msgSeqno = null;
    eInfos = null;
    scrollController.jumpToTop();
    return super.onRefresh();
  }

  @override
  Future<LoadingState<RspSessionMsg>> customGetData() =>
      ImGrpc.syncFetchSessionMsgs(
        talkerId: talkerId,
        beginSeqno: msgSeqno != null ? Int64.ZERO : null,
        endSeqno: msgSeqno,
      );

  Future<LoadingState> onReport(Msg item, int reasonType, String reasonDesc) {
    return MsgHttp.imMsgReport(
      accusedUid: item.senderUid.toInt(),
      reasonType: reasonType,
      reasonDesc: reasonDesc,
      comment: {'group_id': 0, 'msg_key': item.msgKey.toString()},
      extra: {"msg_keys": []},
    );
  }
}
