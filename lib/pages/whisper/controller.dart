import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:protobuf/protobuf.dart' show PbMap;

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart'
    show Offset, Session, SessionMainReply, SessionPageType, ThreeDotItem;
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msgfeed_unread.dart';
import 'package:pilinarafuture/pages/common/common_whisper_controller.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

typedef MsgFeedTopItem = ({
  bool enabled,
  IconData icon,
  String name,
  RouteId route,
});

class WhisperController extends CommonWhisperController<SessionMainReply> {
  @override
  SessionPageType sessionPageType = SessionPageType.SESSION_PAGE_TYPE_HOME;

  late final List<MsgFeedTopItem> msgFeedTopItems;
  final disableLikeMsg = Pref.disableLikeMsg;
  late final ListSignal<int> unreadCounts;

  PbMap<int, Offset>? offset;

  Signal<List<ThreeDotItem>?> threeDotItems = Signal<List<ThreeDotItem>?>(null);
  Signal<List<ThreeDotItem>?> outsideItem = Signal<List<ThreeDotItem>?>(null);

  @override
  void onInit() {
    super.onInit();
    msgFeedTopItems = [
      (
        name: tr('pages.whisper.controller.name_44e50567'),
        icon: Icons.message_outlined,
        route: RouteId.replyMe,
        enabled: true,
      ),
      (
        name: tr('pages.whisper.controller.name_dcab5975'),
        icon: Icons.alternate_email_outlined,
        route: RouteId.atMe,
        enabled: true,
      ),
      (
        name: tr('pages.whisper.controller.name_612b3dbf'),
        icon: Icons.favorite_border_outlined,
        route: RouteId.likeMe,
        enabled: !disableLikeMsg,
      ),
      (
        name: tr('pages.whisper.controller.name_94b7513e'),
        icon: Icons.notifications_none_outlined,
        route: RouteId.sysMsg,
        enabled: true,
      ),
    ];
    unreadCounts = ListSignal(List.filled(msgFeedTopItems.length, 0));
    queryMsgFeedUnread();
    queryData();
  }

  Future<void> queryMsgFeedUnread() async {
    final res = await ImGrpc.getTotalUnread(unreadType: 2);
    if (res case Success(:final response)) {
      final data = MsgFeedUnread.fromJson(response.msgFeedUnread.unread);
      final unreadCounts = [
        data.reply,
        data.at,
        disableLikeMsg ? 0 : data.like,
        data.sysMsg,
      ];
      if (!listEquals(this.unreadCounts, unreadCounts)) {
        this.unreadCounts.value = unreadCounts;
      }
    } else {
      res.toast();
    }
  }

  @override
  List<Session>? getDataList(SessionMainReply response) {
    offset = response.paginationParams.offsets;
    isEnd = !response.paginationParams.hasMore;
    return response.sessions;
  }

  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<SessionMainReply> response,
  ) {
    if (isRefresh) {
      threeDotItems.value = response.response.threeDotItems;
      outsideItem.value = response.response.outsideItem;
    }
    return false;
  }

  @override
  Future<LoadingState<SessionMainReply>> customGetData() =>
      ImGrpc.sessionMain(offset: offset);

  @override
  Future<void> onRefresh() {
    offset = null;
    queryMsgFeedUnread();
    return super.onRefresh();
  }
}
