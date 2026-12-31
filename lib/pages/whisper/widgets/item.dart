import 'dart:convert';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/flutter/morph_menu.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart'
    show Session, SessionId, SessionPageType;
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/avatar_layers.dart';
import 'package:pilinarafuture/pages/whisper_secondary/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/whisper-detail/input.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

class WhisperSessionItem extends StatelessWidget {
  const WhisperSessionItem({
    super.key,
    required this.item,
    required this.onSetTop,
    required this.onSetMute,
    required this.onRemove,
  });

  final Session item;
  final Function(bool isTop, SessionId id) onSetTop;
  final Function(bool isMuted, Int64 talkerUid) onSetMute;
  final ValueChanged<int> onRemove;

  Future<void> _updateAck(BuildContext context) async {
    final talkerUid = item.id.privateId.talkerUid;
    final res = await ImGrpc.sessionDetail(talkerId: talkerUid, sessionType: 1);
    if (res case Success(:final response)) {
      final res = await MsgHttp.ackSessionMsg(
        talkerId: talkerUid.toInt(),
        ackSeqno: response.ackSeqno.toInt(),
      );
      if (res.isSuccess) {
        SmartDialog.showToast(
          tr('pages.whisper.widgets.item.showtoast_3816daaa'),
        );
        item.clearUnread();
        if (context.mounted) {
          (context as Element).markNeedsBuild();
        }
      } else {
        res.toast();
      }
    } else {
      res.toast();
    }
  }

  @override
  Widget build(BuildContext context) {
    final resource =
        item.sessionInfo.avatar.fallbackLayers.layers.firstOrNull?.resource;
    final avatar = resource == null
        ? null
        : resource.hasResImage()
        ? resource.resImage.imageSrc.remote.url
        : resource.hasResAnimation()
        ? resource.resAnimation.webpSrc.remote.url
        : resource.resNativeDraw.drawSrc.remote.url;
    Map? vipInfo = item.sessionInfo.hasVipInfo()
        ? jsonDecode(item.sessionInfo.vipInfo)
        : null;

    final theme = Theme.of(context);

    return ListTile(
      safeArea: true,
      tileColor: item.isPinned
          ? theme.colorScheme.onInverseSurface.withValues(
              alpha: theme.isDark ? 0.4 : 0.8,
            )
          : null,
      onLongPress: () => showDialog(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          clipBehavior: .hardEdge,
          contentPadding: const .symmetric(vertical: 12),
          children: [
            DialogOption(
              onPressed: () {
                finishRoute(dialogContext);
                onSetTop(item.isPinned, item.id);
              },
              child: Text(
                item.isPinned
                    ? tr('pages.whisper.widgets.item.text_2db480c4')
                    : tr('pages.whisper.widgets.item.text_173f88d2'),
              ),
            ),
            if (item.id.privateId.hasTalkerUid()) ...[
              if (kDebugMode || item.hasUnread())
                DialogOption(
                  onPressed: () {
                    finishRoute(dialogContext);
                    _updateAck(context);
                  },
                  child: Text(tr('pages.whisper.widgets.item.text_82f35d89')),
                ),
              DialogOption(
                onPressed: () {
                  finishRoute(dialogContext);
                  onSetMute(item.isMuted, item.id.privateId.talkerUid);
                },
                child: Text(
                  tr('pages.whisper.widgets.item.text_ae6453ed', [
                    item.isMuted
                        ? tr('pages.whisper.widgets.item.argument_3fd47edc')
                        : tr('pages.whisper.widgets.item.argument_8da97ddd'),
                  ]),
                ),
              ),
              DialogOption(
                onPressed: () {
                  finishRoute(dialogContext);
                  showConfirmDialog(
                    context: context,
                    title: Text(tr('pages.whisper.widgets.item.text_6a23a130')),
                    onConfirm: () =>
                        onRemove(item.id.privateId.talkerUid.toInt()),
                  );
                },
                child: Text(tr('pages.whisper.widgets.item.text_2f9daa82')),
              ),
            ],
          ],
        ),
      ),
      onSecondaryTapUp: PlatformUtils.isDesktop
          ? (details) => showMorphMenu(
              context: context,
              position: PageUtils.menuPosition(details.globalPosition),
              clipBehavior: Clip.antiAlias,
              items: <PopupMenuEntry<void>>[
                CustomPopupMenuItem<void>(
                  height: 42,
                  onTap: () => onSetTop(item.isPinned, item.id),
                  child: Text(
                    item.isPinned
                        ? tr('pages.whisper.widgets.item.text_2db480c4')
                        : tr('pages.whisper.widgets.item.text_173f88d2'),
                  ),
                ),
                if (item.id.privateId.hasTalkerUid()) ...[
                  if (kDebugMode || item.hasUnread())
                    CustomPopupMenuItem<void>(
                      height: 42,
                      onTap: () => _updateAck(context),
                      child: Text(
                        tr('pages.whisper.widgets.item.text_82f35d89'),
                      ),
                    ),
                  // if (kDebugMode)
                  //   CustomPopupMenuItem<void>(
                  //     height: 42,
                  //     onTap: () {
                  //       item.unread = Unread(
                  //         style: .UNREAD_STYLE_NUMBER,
                  //         number: .ONE,
                  //       );
                  //       (context as Element).markNeedsBuild();
                  //     },
                  //     child: const Text('标为未读'),
                  //   ),
                  CustomPopupMenuItem<void>(
                    height: 42,
                    onTap: () =>
                        onSetMute(item.isMuted, item.id.privateId.talkerUid),
                    child: Text(
                      tr('pages.whisper.widgets.item.text_ae6453ed', [
                        item.isMuted
                            ? tr('pages.whisper.widgets.item.argument_3fd47edc')
                            : tr(
                                'pages.whisper.widgets.item.argument_8da97ddd',
                              ),
                      ]),
                    ),
                  ),
                  const PopupMenuDivider(height: 10),
                  CustomPopupMenuItem<void>(
                    height: 42,
                    onTap: () => showConfirmDialog(
                      context: context,
                      title: Text(
                        tr('pages.whisper.widgets.item.text_6a23a130'),
                      ),
                      onConfirm: () =>
                          onRemove(item.id.privateId.talkerUid.toInt()),
                    ),
                    child: Text(
                      tr('pages.whisper.widgets.item.text_2f9daa82'),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
              ],
            )
          : null,
      onTap: () {
        if (item.hasUnread()) {
          item.clearUnread();
          if (context.mounted) {
            (context as Element).markNeedsBuild();
          }
        }
        if (item.id.privateId.hasTalkerUid()) {
          nav.push(
            whisperDetailTarget((
              talkerId: item.id.privateId.talkerUid.toInt(),
              name: item.sessionInfo.sessionName,
              face: avatar,
              mid: item.sessionInfo.avatar.hasMid()
                  ? item.sessionInfo.avatar.mid.toInt()
                  : null,
              isLive: item.sessionInfo.isLive,
            )),
          );
          return;
        }

        if (item.id.foldId.hasType()) {
          SessionPageType? sessionPageType = switch (item.id.foldId.type) {
            .SESSION_TYPE_UNKNOWN => .SESSION_PAGE_TYPE_UNKNOWN,
            .SESSION_TYPE_GROUP => .SESSION_PAGE_TYPE_GROUP,
            .SESSION_TYPE_GROUP_FOLD => .SESSION_PAGE_TYPE_GROUP,
            .SESSION_TYPE_UNFOLLOWED => .SESSION_PAGE_TYPE_UNFOLLOWED,
            .SESSION_TYPE_STRANGER => .SESSION_PAGE_TYPE_STRANGER,
            .SESSION_TYPE_DUSTBIN => .SESSION_PAGE_TYPE_DUSTBIN,
            .SESSION_TYPE_CUSTOMER_FOLD => .SESSION_PAGE_TYPE_CUSTOMER,
            .SESSION_TYPE_AI_FOLD => .SESSION_PAGE_TYPE_AI,
            .SESSION_TYPE_CUSTOMER_ACCOUNT => .SESSION_PAGE_TYPE_CUSTOMER,
            _ => null,
          };
          if (sessionPageType != null) {
            Get.to(
              WhisperSecPage(
                name: item.sessionInfo.sessionName,
                sessionPageType: sessionPageType,
              ),
            );
          } else {
            SmartDialog.showToast(item.id.foldId.type.name);
          }
          return;
        }

        if (item.id.hasSystemId()) {
          switch (item.id.systemId.type) {
            case .SESSION_TYPE_SYSTEM:
              nav.open(RouteId.sysMsg);
            case .SESSION_TYPE_AI_FOLD:
            case .SESSION_TYPE_CUSTOMER_ACCOUNT:
            case .SESSION_TYPE_CUSTOMER_FOLD:
            case .SESSION_TYPE_DUSTBIN:
            case .SESSION_TYPE_GROUP:
            case .SESSION_TYPE_GROUP_FOLD:
            case .SESSION_TYPE_PRIVATE:
            case .SESSION_TYPE_STRANGER:
            case .SESSION_TYPE_UNFOLLOWED:
            case .SESSION_TYPE_UNKNOWN:
              SmartDialog.showToast(item.id.systemId.type.name);
          }
        }
      },
      leading: Builder(
        builder: (context) {
          final official = item
              .sessionInfo
              .avatar
              .fallbackLayers
              .layers
              .lastOrNull
              ?.resource
              .resImage
              .imageSrc;

          return GestureDetector(
            onTap: item.sessionInfo.avatar.hasMid()
                ? () => nav.space(item.sessionInfo.avatar.mid)
                : null,
            child: PendantAvatar(
              avatar,
              size: 42,
              badgeSize: 14,
              mid: item.sessionInfo.avatar.mid,
              pendantImage: item.sessionInfo.avatar.pendantUrl,
              vipStatus: vipInfo?['status'],
              officialType: official?.hasLocalValue() == true
                  ? switch (official!.localValue) {
                      3 => 0,
                      4 => 1,
                      _ => null,
                    }
                  : null,
            ),
          );
        },
      ),
      title: Row(
        spacing: 5,
        children: [
          Expanded(
            child: Row(
              spacing: 5,
              children: [
                Flexible(
                  child: Text(
                    item.sessionInfo.sessionName,
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      color:
                          vipInfo?['status'] != null &&
                              vipInfo!['status'] > 0 &&
                              vipInfo['type'] == 2
                          ? theme.colorScheme.vipColor
                          : null,
                    ),
                  ),
                ),
                if (item.sessionInfo.userLabel.style.borderedLabel.hasText())
                  PBadge(
                    isStack: false,
                    type: .line_secondary,
                    size: .small,
                    fontSize: 10,
                    isBold: false,
                    text: item.sessionInfo.userLabel.style.borderedLabel.text,
                  ),
                if (item.sessionInfo.isLive)
                  Image.asset(
                    Assets.livingRect,
                    height: 15,
                    cacheHeight: 15.cacheSize(context),
                    filterQuality: .low,
                  ),
              ],
            ),
          ),
          if (item.hasTimestamp())
            Text(
              DateFormatUtils.dateFormat((item.timestamp ~/ 1000000).toInt()),
              style: TextStyle(fontSize: 12, color: theme.colorScheme.outline),
            ),
        ],
      ),
      subtitle: Row(
        children: [
          Expanded(
            child: Text(
              item.msgSummary.rawMsg,
              maxLines: 1,
              overflow: .ellipsis,
              style: theme.textTheme.labelMedium!.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
          if (item.isMuted)
            Icon(
              size: 16,
              Icons.notifications_off,
              color: theme.colorScheme.outline,
            )
          else if (item.hasUnread() && item.unread.style != .UNREAD_STYLE_NONE)
            Badge(
              label: item.unread.style == .UNREAD_STYLE_NUMBER
                  ? Text(item.unread.number.toString())
                  : null,
            ),
        ],
      ),
    );
  }
}
