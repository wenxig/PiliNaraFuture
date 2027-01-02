import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/messages/data/notices.dart';
import 'package:pilinarafuture/features/messages/presentation/notice_list.dart';
import 'package:pilinarafuture/features/messages/presentation/notices.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pbenum.dart'
    show IMSettingType;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/item.dart';
import 'package:pilinarafuture/pages/whisper_settings/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/msg-like-detail/input.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

class LikeMePage extends StatefulWidget {
  const LikeMePage({super.key});

  @override
  State<LikeMePage> createState() => _LikeMePageState();
}

class _LikeMePageState extends State<LikeMePage> with ModelOwner {
  late final _controller = own(NoticeController(Notifications.likes()));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.msg_feed_top.like_me.view.text_612b3dbf')),
        actions: [
          IconButton(
            onPressed: () => openPage<void>(
              context,
              (_) => const WhisperSettingsPage(
                imSettingType: IMSettingType.SETTING_TYPE_OLD_RECEIVE_LIKE,
              ),
            ),
            icon: Icon(
              size: 20,
              Icons.settings,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: NoticeList(
        controller: _controller,
        itemBuilder: (context, item) => _buildItem(context, theme, item),
        grouped: true,
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    ThemeData theme,
    MsgLikeItem item,
  ) {
    final users = item.users ?? const [];
    final firstUser = users.firstOrNull;
    final count = item.counts ?? users.length;
    Widget avatar;
    if (firstUser == null) {
      avatar = const SizedBox.square(
        dimension: 45,
        child: Icon(Icons.person_outline),
      );
    } else if (users.length == 1) {
      avatar = PressTarget(
        onTap: () => nav.space(firstUser.mid),
        child: PendantAvatar(
          firstUser.avatar,
          size: 45,
          mid: firstUser.mid,
        ),
      );
    } else {
      avatar = SizedBox(
        width: 45,
        height: 45,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var j = 0; j < users.length && j < 4; j++) ...[
              Positioned(
                left: 15.0 * (j % 2),
                top: 15.0 * (j ~/ 2),
                child: PendantAvatar(
                  users[j].avatar,
                  size: 30,
                  mid: users[j].mid,
                ),
              ),
            ],
          ],
        ),
      );
    }
    void onLongPress() => showAppDialog<void>(
      context: context,
      builder: (dialog) {
        final isNotice = item.noticeState == 0;
        return SimpleDialog(
          clipBehavior: Clip.hardEdge,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            DialogOption(
              onPressed: () {
                dismissRoute(dialog);
                showConfirmDialog(
                  context: context,
                  title: Text(
                    tr('pages.msg_feed_top.like_me.view.text_2f9daa82'),
                  ),
                  content: Text(
                    tr('pages.msg_feed_top.like_me.view.text_ee964aee'),
                  ),
                  onConfirm: () => _controller.onRemove(item.id),
                );
              },
              child: Text(
                tr('pages.msg_feed_top.like_me.view.text_2f9daa82'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
            DialogOption(
              onPressed: () {
                dismissRoute(dialog);
                if (isNotice) {
                  showConfirmDialog(
                    context: context,
                    title: Text(
                      tr('pages.msg_feed_top.like_me.view.text_f958b7dd'),
                    ),
                    content: Text(
                      tr('pages.msg_feed_top.like_me.view.text_67c4f839'),
                    ),
                    onConfirm: () => _controller.onSetNotice(item, isNotice),
                  );
                } else {
                  _controller.onSetNotice(item, isNotice);
                }
              },
              child: Text(
                isNotice
                    ? tr('pages.msg_feed_top.like_me.view.text_f958b7dd')
                    : tr('pages.msg_feed_top.like_me.view.text_ad09ee6e'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        );
      },
    );
    final flight = VideoCardFlight(context, item.item?.image);
    return AppListTile(
      safeArea: true,
      onTap: flight.tap(() {
        String? nativeUri = item.item?.nativeUri;
        bool isInvalid =
            nativeUri == null || nativeUri.isEmpty || nativeUri.startsWith('?');
        if (count > 1 && item.id != null) {
          nav.push(
            msgLikeDetailTarget((
              cardId: item.id!.toString(),
              uri: isInvalid ? null : nativeUri,
              counts: count,
            )),
          );
          return;
        }
        if (isInvalid) {
          return;
        }
        nav.links.routeUrl(nativeUri);
      }),
      onLongPress: onLongPress,
      onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
      leading: avatar,
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: firstUser?.nickname ?? '',
              style: theme.textTheme.titleSmall!.copyWith(
                height: 1.5,
                color: theme.colorScheme.primary,
              ),
            ),
            if (count > 1)
              TextSpan(
                text: tr('pages.msg_feed_top.like_me.view.text_11bf115f', [
                  count,
                ]),
                style: theme.textTheme.titleSmall!.copyWith(
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            TextSpan(
              text: tr('pages.msg_feed_top.like_me.view.text_017bfcfc', [
                item.item?.business,
              ]),
              style: theme.textTheme.titleSmall!.copyWith(
                height: 1.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.item?.title?.isNotEmpty == true) ...[
            const SizedBox(height: 4),
            Text(
              item.item!.title!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.outline,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            DateFormatUtils.dateFormat(item.likeTime),
            style: theme.textTheme.bodyMedium!.copyWith(
              fontSize: 13,
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.item?.image?.isNotEmpty == true)
            flight.cover(
              NetworkImgLayer(
                width: 45,
                height: 45,
                src: item.item!.image,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
              ),
            ),
          if (item.noticeState == 1) ...[
            if (item.item?.image?.isNotEmpty == true) const SizedBox(width: 4),
            Icon(
              size: 18,
              Icons.notifications_off,
              color: theme.colorScheme.outline,
            ),
          ],
        ],
      ),
    );
  }
}
