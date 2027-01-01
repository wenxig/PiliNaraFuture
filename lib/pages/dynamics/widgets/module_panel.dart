import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/audio/presentation/navigation.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pbenum.dart'
    show PlaylistSource;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/live_panel.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/live_rcmd_panel.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/video_panel.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';

Widget noneWidget(ThemeData theme, String? tips) => Row(
  spacing: 5,
  children: [
    Icon(Icons.error, size: 18, color: theme.colorScheme.outline),
    Flexible(
      child: Text(
        tips ?? tr('pages.dynamics.widgets.module_panel.text_2fe5a8d0'),
        style: TextStyle(color: theme.colorScheme.outline),
      ),
    ),
  ],
);

Widget module(
  BuildContext context, {
  required int floor,
  required ThemeData theme,
  required DynamicItemModel item,
  required bool isDetail,
}) {
  final moduleDynamic = item.modules.moduleDynamic;
  final major = moduleDynamic?.major;

  if (major?.type == 'MAJOR_TYPE_NONE') {
    return noneWidget(theme, major?.none?.tips);
  }

  switch (item.type) {
    case 'DYNAMIC_TYPE_NONE':
      return Row(
        spacing: 4,
        children: [
          const Icon(FontAwesomeIcons.ghost, size: 14),
          Flexible(
            child: Text(
              major?.none?.tips ??
                  tr('pages.dynamics.widgets.module_panel.text_2fe5a8d0'),
            ),
          ),
        ],
      );
    // 图文
    case 'DYNAMIC_TYPE_DRAW':
    // 文章
    case 'DYNAMIC_TYPE_ARTICLE':
    case 'DYNAMIC_TYPE_WORD':
      return const SizedBox.shrink();
    // 视频
    case 'DYNAMIC_TYPE_AV':
    case 'DYNAMIC_TYPE_UGC_SEASON':
    case 'DYNAMIC_TYPE_PGC':
    case 'DYNAMIC_TYPE_PGC_UNION':
    case 'DYNAMIC_TYPE_COURSES_SEASON':
      return videoSeasonWidget(
        context,
        theme: theme,
        item: item,
        floor: floor,
        isDetail: isDetail,
      );
    // 直播
    case 'DYNAMIC_TYPE_SUBSCRIPTION_NEW'
        when major?.type == 'MAJOR_TYPE_SUBSCRIPTION_NEW':
    case 'DYNAMIC_TYPE_LIVE_RCMD':
      return liveRcmdPanel(
        context,
        theme: theme,
        isDetail: isDetail,
        item: item,
        floor: floor,
      );
    // 直播
    case 'DYNAMIC_TYPE_LIVE':
      return livePanel(
        context,
        theme: theme,
        item: item,
        floor: floor,
        isDetail: isDetail,
      );
    // 活动
    case 'DYNAMIC_TYPE_COMMON_SQUARE':
      final common = major?.common ?? major?.upowerCommon;
      if (common == null) return const SizedBox.shrink();
      final flight = VideoCardFlight(context, common.cover);
      final url = common.jumpUrl;
      return Material(
        color: floor == 1
            ? theme.dividerColor.withValues(alpha: 0.08)
            : theme.colorScheme.surface,
        shape: floor == 1
            ? null
            : const RoundedRectangleBorder(borderRadius: Style.mdRadius),
        child: InkWell(
          borderRadius: floor == 1 ? null : Style.mdRadius,
          onTap: flight.tap(
            url == null || url.isEmpty
                ? null
                : () {
                    if (url.contains('bangumi/play') && openSeriesLink(url)) {
                      return;
                    }
                    openLink(url, inApp: true);
                  },
          ),
          child: Padding(
            padding: const EdgeInsets.only(
              left: 12,
              top: 10,
              right: 12,
              bottom: 10,
            ),
            child: Row(
              spacing: 10,
              children: [
                if (common.cover?.isNotEmpty ?? false)
                  flight.cover(
                    ClipRRect(
                      borderRadius: const BorderRadius.all(Radius.circular(6)),
                      child: CachedNetworkImage(
                        width: 45,
                        height: 45,
                        fit: BoxFit.cover,
                        memCacheWidth: 45.cacheSize(context),
                        imageUrl: safeThumbnailUrl(common.cover),
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    spacing: 2,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${common.titlePrefix ?? ''}${common.title ?? ''}',
                        style: TextStyle(color: theme.colorScheme.primary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (common.desc?.isNotEmpty ?? false)
                        Text(
                          common.desc!,
                          style: TextStyle(
                            color: theme.colorScheme.outline,
                            fontSize: theme.textTheme.labelMedium!.fontSize,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    case 'DYNAMIC_TYPE_MUSIC':
      final music = major?.music;
      if (music == null) return noneWidget(theme, null);
      final borderRadius = floor == 1 ? null : Style.mdRadius;
      final Color bgColor = floor == 1
          ? theme.dividerColor.withValues(alpha: 0.08)
          : theme.colorScheme.surface;
      return Material(
        color: bgColor,
        borderRadius: borderRadius,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: music.id == null
              ? null
              : () => openAudio(
                  oid: music.id!,
                  itemType: 3,
                  from: PlaylistSource.AUDIO_CARD,
                ),
          child: Padding(
            padding: const EdgeInsets.only(
              left: 12,
              top: 10,
              right: 12,
              bottom: 10,
            ),
            child: Row(
              spacing: 10,
              children: [
                NetworkImgLayer(
                  width: 45,
                  height: 45,
                  src: music.cover,
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        music.title ?? '',
                        style: TextStyle(color: theme.colorScheme.primary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        music.label ?? '',
                        style: TextStyle(
                          color: theme.colorScheme.outline,
                          fontSize: theme.textTheme.labelMedium!.fontSize,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    case 'DYNAMIC_TYPE_MEDIALIST':
      final list = major?.medialist;
      if (list == null) return noneWidget(theme, null);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (floor == 1) const SizedBox(width: 12),
          if (list.cover?.isNotEmpty == true) ...[
            Stack(
              clipBehavior: Clip.none,
              children: [
                Hero(
                  tag: list.cover!,
                  child: NetworkImgLayer(
                    width: 180,
                    height: 110,
                    src: list.cover,
                  ),
                ),
                PBadge(right: 6, top: 6, text: list.badge?.text),
              ],
            ),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: SizedBox(
              height: 110,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text(
                    list.title ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: theme.textTheme.titleMedium!.fontSize,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (list.subTitle != null) ...[
                    const Spacer(),
                    Text(
                      list.subTitle!,
                      style: TextStyle(
                        fontSize: theme.textTheme.labelLarge!.fontSize,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (floor == 1) const SizedBox(width: 12),
        ],
      );

    default:
      return Padding(
        padding: floor == 1
            ? const EdgeInsets.symmetric(horizontal: 12)
            : EdgeInsets.zero,
        child: Text(
          tr('pages.dynamics.widgets.module_panel.text_86f2ee67', [
            item.idStr,
            item.type,
          ]),
        ),
      );
  }
}
