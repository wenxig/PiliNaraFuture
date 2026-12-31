import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/flutter/live_list_view.dart';
import 'package:pilinarafuture/common/widgets/flutter/morph_menu.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/gesture/tap_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show platformClampingPhysics;
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';
import 'package:pilinarafuture/models_new/live/live_superchat/item.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/pages/live_room/send_danmaku/open.dart';
import 'package:pilinarafuture/pages/live_room/superchat/superchat_card.dart';
import 'package:pilinarafuture/pages/member/widget/medal_widget.dart';
import 'package:pilinarafuture/pages/video/widgets/header_control.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/utils.dart';

class LiveRoomChatPanel extends StatelessWidget {
  const LiveRoomChatPanel({
    super.key,
    required this.liveRoomController,
    required this.isPP,
  });

  final LiveRoomController liveRoomController;
  final bool isPP;

  bool get disableAutoScroll => liveRoomController.disableAutoScroll.value;

  @override
  Widget build(BuildContext context) {
    late final bg = isPP
        ? Colors.black.withValues(alpha: 0.4)
        : const Color(0x15FFFFFF);
    const nameColor = Color(0xFFAFE3F6);
    late final colorScheme = ColorScheme.of(context);
    late final primary = colorScheme.isDark
        ? colorScheme.primary
        : colorScheme.inversePrimary;
    return Stack(
      children: [
        SignalBuilder(
          builder: (_) => LiveListView.separated(
            key: const PageStorageKey(LiveRoomChatPanel),
            // multiply by 2 to account for separators
            initialIndex: liveRoomController.trimDmIndex * 2,
            padding: const .symmetric(horizontal: 16),
            controller: liveRoomController.scrollController,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemCount: liveRoomController.builtLength =
                liveRoomController.messages.length,
            physics: platformClampingPhysics,
            itemBuilder: (_, index) {
              liveRoomController.chatSimpleIndex = index;
              final item = liveRoomController.messages[index];
              if (item is DanmakuMsg) {
                WidgetSpan? medal;
                if (item.medalInfo case final medalInfo?) {
                  try {
                    medal = WidgetSpan(
                      child: Padding(
                        padding: const .only(right: 4),
                        child: MedalWidget.fromMedalInfo(
                          medal: medalInfo,
                          padding: MedalWidget.mediumPadding,
                        ),
                      ),
                    );
                  } catch (e, s) {
                    if (kDebugMode) {
                      Utils.reportError(e, s);
                    }
                  }
                }
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Builder(
                    builder: (itemContext) {
                      return Container(
                        padding: const .symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: const .all(.circular(14)),
                        ),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              if (item.extra.mid == liveRoomController.ruid)
                                WidgetSpan(
                                  child: Padding(
                                    padding: const .only(right: 4),
                                    child: PBadge(
                                      text: tr(
                                        'pages.live_room.widgets.chat_panel.text_a41fab00',
                                      ),
                                      isStack: false,
                                      type: .line_primary,
                                    ),
                                  ),
                                ),
                              ?medal,
                              TextSpan(
                                text: '${item.name}: ',
                                style: const TextStyle(
                                  color: nameColor,
                                  fontSize: 15,
                                ),
                                recognizer: item.extra.mid == 0
                                    ? null
                                    : (NoDeadlineTapGestureRecognizer()
                                        ..onTapUp = (e) => _showMsgMenu(
                                          context,
                                          itemContext,
                                          e,
                                          item,
                                        )),
                              ),
                              if (item.reply case final reply?)
                                TextSpan(
                                  text: '@${reply.name} ',
                                  style: TextStyle(
                                    color: primary,
                                    fontSize: 15,
                                  ),
                                  recognizer: NoDeadlineTapGestureRecognizer()
                                    ..onTap = () => nav.space(reply.mid),
                                ),
                              _buildMsg(item),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
              }
              if (item is SuperChatItem) {
                return SuperChatCard(
                  item: item,
                  persistentSC: true,
                  superChatTimeType: liveRoomController.superChatTimeType,
                  onReport: () => liveRoomController.reportSC(context, item),
                );
              }
              return null;
            },
          ),
        ),
        SignalBuilder(
          builder: (_) => liveRoomController.disableAutoScroll.value
              ? Positioned(
                  right: 12,
                  bottom: 0,
                  child: ElevatedButton.icon(
                    style: const ButtonStyle(visualDensity: .comfortable),
                    icon: const Icon(Icons.arrow_downward_rounded, size: 20),
                    label: Text(
                      tr('pages.live_room.widgets.chat_panel.text_2fdb6c46'),
                    ),
                    onPressed: liveRoomController.handleJumpToBottom,
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  InlineSpan _buildMsg(DanmakuMsg message) {
    final parts = <InlineSpan>[];
    var start = 0;
    for (final part in message.images) {
      if (part.start > start) {
        parts.add(TextSpan(text: message.text.substring(start, part.start)));
      }
      final height = message.uemote?.url.isNotEmpty == true ? 44.0 : 22.0;
      final label = message.text.substring(part.start, part.end);
      parts.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Image(
            image: CachedNetworkImageProvider(part.image.url),
            width: height * part.image.aspectRatio,
            height: height,
            fit: BoxFit.contain,
            semanticLabel: label,
            errorBuilder: (_, _, _) =>
                Text(label, style: const TextStyle(color: Colors.white)),
          ),
        ),
      );
      start = part.end;
    }
    return TextSpan(
      style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
      children: [
        ...parts,
        if (start < message.text.length)
          TextSpan(text: message.text.substring(start)),
      ],
    );
  }

  void _showMsgMenu(
    BuildContext context,
    BuildContext itemContext,
    TapUpDetails details,
    DanmakuMsg item,
  ) {
    final dx = details.globalPosition.dx;
    final renderBox = itemContext.findRenderObject() as RenderBox;
    final dy =
        details.globalPosition.dy -
        details.localPosition.dy +
        renderBox.size.height -
        4; // padding
    final autoScroll =
        liveRoomController.autoScroll &&
        !liveRoomController.disableAutoScroll.value;
    if (autoScroll) {
      liveRoomController.autoScroll = false;
    }
    showMorphMenu(
      context: context,
      position: RelativeRect.fromLTRB(dx, dy, dx, 0),
      clipBehavior: Clip.antiAlias,
      items: <PopupMenuEntry<Never>>[
        CustomPopupMenuItem(
          height: 38,
          child: Text(item.name, style: const TextStyle(fontSize: 13)),
        ),
        const CustomPopupMenuDivider(height: 1),
        if (item.text.isNotEmpty)
          CustomPopupMenuItem(
            height: 38,
            onTap: () => Utils.copyText(item.text),
            child: Text(
              tr('sync.copyDm'),
              style: const TextStyle(fontSize: 13),
            ),
          ),
        CustomPopupMenuItem(
          height: 38,
          onTap: () => Utils.copyText(Utils.jsonEncoder.convert(item.toJson())),
          child: Text(
            tr('pages.live_room.widgets.chat_panel.text_f6ca0e5f'),
            style: const TextStyle(fontSize: 13),
          ),
        ),
        CustomPopupMenuItem(
          height: 38,
          onTap: () => nav.space(item.extra.mid),
          child: Text(
            tr('pages.live_room.widgets.chat_panel.text_a756193f'),
            style: const TextStyle(fontSize: 13),
          ),
        ),
        if (liveRoomController.isMainLogin) ...[
          CustomPopupMenuItem(
            height: 38,
            onTap: () => liveRoomController.onAtUser(context, item),
            child: Text(
              tr('pages.live_room.widgets.chat_panel.text_a327ea2f'),
              style: const TextStyle(fontSize: 13),
            ),
          ),
          CustomPopupMenuItem(
            height: 38,
            onTap: () async {
              final res = await LiveHttp.liveShieldUser(
                uid: item.extra.mid,
                roomid: liveRoomController.roomId,
                type: 1,
              );
              if (res.isSuccess) {
                SmartDialog.showToast(
                  tr('pages.live_room.widgets.chat_panel.showtoast_e04041df'),
                );
              } else {
                res.toast();
              }
            },
            child: Text(
              tr('pages.live_room.widgets.chat_panel.text_acd50c21'),
              style: const TextStyle(fontSize: 13),
            ),
          ),
          CustomPopupMenuItem(
            height: 38,
            onTap: () => HeaderControl.reportLiveDanmaku(
              context,
              roomId: liveRoomController.roomId,
              msg: item.text,
              extra: item.extra,
            ),
            child: Text(
              tr('pages.live_room.widgets.chat_panel.text_c312e331'),
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ],
    ).whenComplete(() {
      if (autoScroll && context.mounted) {
        liveRoomController
          ..autoScroll = true
          ..scrollToBottom();
      }
    });
  }
}
