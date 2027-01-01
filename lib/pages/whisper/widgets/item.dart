import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/menu/transition.dart';
import 'package:pilinarafuture/design/menu_position.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/features/messages/data/inbox.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart'
    show Session, SessionPageType;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/avatar_layers.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/whisper-detail/input.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

class WhisperSessionItem extends StatelessWidget {
  const WhisperSessionItem({
    super.key,
    required this.item,
    required this.onAction,
    required this.onOpen,
    required this.openFolder,
  });

  final Session item;
  final ValueChanged<InboxAction> onAction;
  final VoidCallback onOpen;
  final ValueChanged<SessionPageType> openFolder;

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
    Map<String, dynamic>? vipInfo = item.sessionInfo.hasVipInfo()
        ? jsonDecode(item.sessionInfo.vipInfo)
        : null;

    final theme = Theme.of(context);

    return AppListTile(
      safeArea: true,
      tileColor: item.isPinned
          ? theme.colorScheme.onInverseSurface.withValues(
              alpha: theme.isDark ? 0.4 : 0.8,
            )
          : null,
      onLongPress: () => showAppDialog<void>(
        context: context,
        builder: (dialogContext) => SimpleDialog(
          clipBehavior: .hardEdge,
          contentPadding: const .symmetric(vertical: 12),
          children: [
            DialogOption(
              onPressed: () {
                dismissRoute(dialogContext);
                onAction(item.isPinned ? .unpin : .pin);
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
                    dismissRoute(dialogContext);
                    onAction(.acknowledge);
                  },
                  child: Text(tr('pages.whisper.widgets.item.text_82f35d89')),
                ),
              DialogOption(
                onPressed: () {
                  dismissRoute(dialogContext);
                  onAction(item.isMuted ? .unmute : .mute);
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
                  dismissRoute(dialogContext);
                  showConfirmDialog(
                    context: context,
                    title: Text(tr('pages.whisper.widgets.item.text_6a23a130')),
                    onConfirm: () => onAction(.remove),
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
              position: menuPosition(details.globalPosition),
              clipBehavior: Clip.antiAlias,
              items: <PopupMenuEntry<void>>[
                CustomPopupMenuItem<void>(
                  height: 42,
                  onTap: () => onAction(item.isPinned ? .unpin : .pin),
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
                      onTap: () => onAction(.acknowledge),
                      child: Text(
                        tr('pages.whisper.widgets.item.text_82f35d89'),
                      ),
                    ),
                  CustomPopupMenuItem<void>(
                    height: 42,
                    onTap: () => onAction(item.isMuted ? .unmute : .mute),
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
                      onConfirm: () => onAction(.remove),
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
        onOpen();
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
            openFolder(sessionPageType);
          } else {
            SmartDialog.showToast(item.id.foldId.type.name);
          }
          return;
        }

        if (item.id.hasSystemId()) {
          switch (item.id.systemId.type) {
            case .SESSION_TYPE_SYSTEM:
              nav.open<void>(RouteId.sysMsg);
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

          return PressTarget(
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
