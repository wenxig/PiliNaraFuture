import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/features/messages/data/notices.dart';
import 'package:pilinarafuture/features/messages/presentation/notice_list.dart';
import 'package:pilinarafuture/features/messages/presentation/notices.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pbenum.dart'
    show IMSettingType;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msg_reply/item.dart';
import 'package:pilinarafuture/pages/whisper_settings/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

class ReplyMePage extends StatefulWidget {
  const ReplyMePage({super.key});

  @override
  State<ReplyMePage> createState() => _ReplyMePageState();
}

class _ReplyMePageState extends State<ReplyMePage> with ModelOwner {
  late final _controller = own(NoticeController(Notifications.replies()));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.msg_feed_top.reply_me.view.text_44e50567')),
        actions: [
          IconButton(
            onPressed: () => openPage<void>(
              context,
              (_) => const WhisperSettingsPage(
                imSettingType: IMSettingType.SETTING_TYPE_OLD_REPLY_ME,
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
      ),
    );
  }

  Widget _buildItem(BuildContext context, ThemeData theme, MsgReplyItem item) {
    void onLongPress() => showConfirmDialog(
      context: context,
      title: Text(
        tr('pages.msg_feed_top.reply_me.view.text_a05abc4a'),
      ),
      onConfirm: () => _controller.onRemove(item.id),
    );

    return AppListTile(
      safeArea: true,
      onTap: () {
        String? nativeUri = item.item?.nativeUri;
        if (nativeUri == null ||
            nativeUri.isEmpty ||
            nativeUri.startsWith('?')) {
          return;
        }
        nav.links.routeUrl(
          nativeUri,
          businessId: item.item?.businessId,
          oid: item.item?.subjectId,
        );
      },
      onLongPress: onLongPress,
      onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
      leading: PressTarget(
        onTap: () => nav.space(item.user?.mid),
        child: PendantAvatar(
          item.user?.avatar,
          size: 45,
          mid: item.user?.mid,
        ),
      ),
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: "${item.user?.nickname}",
              style: theme.textTheme.titleSmall!.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            if (item.isMulti == 1)
              TextSpan(
                text: tr(
                  'pages.msg_feed_top.reply_me.view.text_6a9e77cb',
                ),
                style: theme.textTheme.titleSmall!.copyWith(
                  fontSize: 12,
                ),
              ),
            TextSpan(
              text: tr(
                'pages.msg_feed_top.reply_me.view.text_00039260',
                [item.item?.business, item.counts],
              ),
              style: theme.textTheme.titleSmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(
            item.item?.sourceContent ?? "",
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 4),
          if (item.item?.targetReplyContent != null &&
              item.item?.targetReplyContent != "")
            Text(
              "| ${item.item?.targetReplyContent}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium!.copyWith(
                color: theme.colorScheme.outline,
                height: 1.5,
              ),
            ),
          if (item.item?.rootReplyContent != null &&
              item.item?.rootReplyContent != "")
            Text(
              " | ${item.item?.rootReplyContent}",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium!.copyWith(
                color: theme.colorScheme.outline,
                height: 1.5,
              ),
            ),
          Text(
            DateFormatUtils.dateFormat(item.replyTime),
            style: theme.textTheme.bodyMedium!.copyWith(
              fontSize: 13,
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}
