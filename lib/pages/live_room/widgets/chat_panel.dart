import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show platformClampingPhysics;
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/menu/transition.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/features/danmaku/presentation/actions.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/features/live/presentation/chat_list.dart';
import 'package:pilinarafuture/features/live/presentation/superchat_card.dart';
import 'package:pilinarafuture/features/people/presentation/medal_badge.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';
import 'package:pilinarafuture/pages/live_room/controller.dart';
import 'package:pilinarafuture/pages/live_room/send_danmaku/open.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/utils.dart';

class LiveRoomChatPanel extends StatelessWidget {
  const LiveRoomChatPanel({
    super.key,
    required this.liveRoomController,
    required this.isPP,
    this.controller,
  });

  final LiveRoomController liveRoomController;
  final bool isPP;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => LiveChatList(
    feed: liveRoomController.chat,
    controller: controller,
    rowBuilder: _row,
    physics: platformClampingPhysics,
    jumpButton: (jump) => ElevatedButton.icon(
      style: const ButtonStyle(visualDensity: .comfortable),
      icon: const Icon(Icons.arrow_downward_rounded, size: 20),
      label: Text(tr('pages.live_room.widgets.chat_panel.text_2fdb6c46')),
      onPressed: jump,
    ),
  );

  Widget _row(BuildContext context, ChatEntry entry) {
    late final bg = isPP
        ? Colors.black.withValues(alpha: 0.4)
        : const Color(0x15FFFFFF);
    const nameColor = Color(0xFFAFE3F6);
    late final colorScheme = ColorScheme.of(context);
    late final primary = colorScheme.isDark
        ? colorScheme.primary
        : colorScheme.inversePrimary;
    switch (entry) {
      case PublicMessage(message: final item):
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
          child: LinkBuilder(
            linkOwner: item,
            builder: (itemContext, links) {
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
                            : (links.tap()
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
                          recognizer: links.tap()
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
      case PaidMessage(:final item):
        return SuperChatCard(
          item: item,
          persistentSC: true,
          superChatTimeType: liveRoomController.superChatTimeType,
          onReport: () => liveRoomController.reportSC(context, item),
        );
    }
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
    final resume = liveRoomController.chat.hold();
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
            onTap: () => DanmakuActions.reportLive(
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
    ).whenComplete(resume);
  }
}
