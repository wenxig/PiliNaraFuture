import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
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
import 'package:pilinarafuture/models_new/msg/msg_at/item.dart';
import 'package:pilinarafuture/pages/whisper_settings/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

class AtMePage extends StatefulWidget {
  const AtMePage({super.key});

  @override
  State<AtMePage> createState() => _AtMePageState();
}

class _AtMePageState extends State<AtMePage> with ModelOwner {
  late final _controller = own(NoticeController(Notifications.mentions()));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.msg_feed_top.at_me.view.text_d9524f04')),
        actions: [
          IconButton(
            onPressed: () => openPage<void>(
              context,
              (_) => const WhisperSettingsPage(
                imSettingType: IMSettingType.SETTING_TYPE_OLD_AT_ME,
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

  Widget _buildItem(BuildContext context, ThemeData theme, MsgAtItem item) {
    final flight = VideoCardFlight(context, item.item?.image);
    void onLongPress() => showConfirmDialog(
      context: context,
      title: Text(tr('pages.msg_feed_top.at_me.view.text_a05abc4a')),
      onConfirm: () => _controller.onRemove(item.id),
    );
    return AppListTile(
      safeArea: true,
      onTap: flight.tap(() {
        String? nativeUri = item.item?.nativeUri;
        if (nativeUri == null ||
            nativeUri.isEmpty ||
            nativeUri.startsWith('?')) {
          return;
        }
        nav.links.routeUrl(nativeUri);
      }),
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
            TextSpan(
              text: tr(
                'pages.msg_feed_top.at_me.view.text_321ab1b7',
                [item.item?.business],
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
          if (item.item?.sourceContent?.isNotEmpty == true) ...[
            const SizedBox(height: 4),
            Text(
              item.item!.sourceContent!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            DateFormatUtils.dateFormat(item.atTime),
            style: theme.textTheme.bodyMedium!.copyWith(
              fontSize: 13,
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
      trailing: item.item?.image?.isNotEmpty == true
          ? flight.cover(
              NetworkImgLayer(
                width: 45,
                height: 45,
                src: item.item?.image,
                borderRadius: const BorderRadius.all(
                  Radius.circular(8),
                ),
              ),
            )
          : null,
    );
  }
}
