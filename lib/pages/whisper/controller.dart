import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/presentation/inbox.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart'
    show SessionPageType;
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msgfeed_unread.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef MsgFeedTopItem = ({
  bool enabled,
  IconData icon,
  String name,
  RouteId route,
});

final class WhisperController extends InboxController {
  WhisperController() : super(SessionPageType.SESSION_PAGE_TYPE_HOME);
  int _read = 0;
  final _openedAt = List.filled(4, 0);

  void openFeed(int index) {
    _openedAt[index] = _read;
    unreadCounts[index] = 0;
  }

  late final List<MsgFeedTopItem> msgFeedTopItems;
  final disableLikeMsg = prefs.read(K.disableLikeMsg);
  late final ListSignal<int> unreadCounts;

  @override
  void initialize() {
    super.initialize();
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
  }

  Future<void> queryMsgFeedUnread() async {
    final read = ++_read;
    final res = await ImGrpc.getTotalUnread(unreadType: 2);
    if (!current || read != _read) return;
    if (res case Success(:final response)) {
      final data = MsgFeedUnread.fromJson(response.msgFeedUnread.unread);
      final unreadCounts = [
        data.reply,
        data.at,
        disableLikeMsg ? 0 : data.like,
        data.sysMsg,
      ];
      for (var i = 0; i < unreadCounts.length; i++) {
        if (_openedAt[i] == read) unreadCounts[i] = 0;
      }
      if (!listEquals(this.unreadCounts, unreadCounts)) {
        this.unreadCounts.value = unreadCounts;
      }
    } else {
      res.toast();
    }
  }

  @override
  Future<void> onRefresh() {
    if (current) queryMsgFeedUnread();
    return super.onRefresh();
  }
}
