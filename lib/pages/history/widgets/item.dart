import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/features/watch_later/presentation/actions.dart';
import 'package:pilinarafuture/common/widgets/video_card/watch_progress.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/select_mask.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

class HistoryItem extends StatelessWidget {
  final HistoryItemModel item;
  final MultiSelectBase ctr;
  final void Function(int kid, String business) onDelete;

  const HistoryItem({
    super.key,
    required this.item,
    required this.ctr,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final flight = VideoCardFlight(
      context,
      item.cover?.isNotEmpty == true ? item.cover : item.covers?.firstOrNull,
    );
    final theme = Theme.of(context);
    final hasDuration = item.hasDuration;
    final business = item.history.business;
    final enableMultiSelect = ctr.enableMultiSelect.value;

    final onLongPress = enableMultiSelect
        ? null
        : () => ctr
            ..enableMultiSelect.value = true
            ..onSelect(item);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: flight.tap(
          enableMultiSelect
              ? () => ctr.onSelect(item)
              : () => onPushHistory(item),
        ),
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Style.safeSpace,
                vertical: 5,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: Style.aspectRatio,
                    child: LayoutBuilder(
                      builder: (context, boxConstraints) {
                        double maxWidth = boxConstraints.maxWidth;
                        double maxHeight = boxConstraints.maxHeight;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            flight.cover(
                              NetworkImgLayer(
                                src: item.cover?.isNotEmpty == true
                                    ? item.cover
                                    : item.covers?.firstOrNull ?? '',
                                width: maxWidth,
                                height: maxHeight,
                              ),
                            ),
                            ?item.label,
                            if (hasDuration)
                              ...item.progressIndicator(theme.colorScheme),
                            Positioned.fill(
                              child: selectedItemMask(
                                theme.colorScheme,
                                ctr.selection,
                                item,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  content(context, theme),
                ],
              ),
            ),
            Positioned(
              right: 12,
              bottom: 0,
              width: 29,
              height: 29,
              child: StaticPopupMenuButton(
                padding: EdgeInsets.zero,
                tooltip: tr('pages.history.widgets.item.tooltip_df081a16'),
                icon: Icon(
                  Icons.more_vert_outlined,
                  color: theme.colorScheme.outline,
                  size: 18,
                ),
                itemBuilder: (_) => [
                  if (item.authorMid != null &&
                      item.authorName?.isNotEmpty == true)
                    PopupMenuItem(
                      onTap: () => nav.space(item.authorMid),
                      height: 38,
                      child: Row(
                        children: [
                          const Icon(MdiIcons.accountCircleOutline, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            tr('pages.history.widgets.item.text_452f6f14', [
                              item.authorName,
                            ]),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  if (business != 'pgc' &&
                      item.badge != '番剧' &&
                      item.tagName?.contains('动画') != true &&
                      business != 'live' &&
                      business?.contains('article') != true)
                    PopupMenuItem(
                      onTap: () =>
                          addToWatchLater(bvid: item.history.bvid),
                      height: 38,
                      child: Row(
                        children: [
                          const Icon(Icons.watch_later_outlined, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            tr('pages.history.widgets.item.text_5d2cb017'),
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  PopupMenuItem(
                    onTap: () => onDelete(item.kid!, business!),
                    height: 38,
                    child: Row(
                      children: [
                        const Icon(Icons.close_outlined, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          tr('pages.history.widgets.item.text_f2cf9101'),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget content(BuildContext context, ThemeData theme) {
    final large = MediaQuery.textScalerOf(context).scale(14) > 17;
    final episode =
        item.history.business == 'pgc' && item.showTitle?.isNotEmpty == true;

    return Expanded(
      child: Column(
        spacing: 2,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              item.title ?? '—',
              style: TextStyle(
                fontSize: theme.textTheme.bodyMedium!.fontSize,
                height: 1.42,
                letterSpacing: 0.3,
              ),
              maxLines: large || episode || (item.videos ?? 1) > 1 ? 1 : 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (episode)
            Expanded(
              child: Text(
                item.showTitle!,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.outline,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if ((!episode || !large) && item.authorName?.isNotEmpty == true)
            Text(
              item.authorName!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: theme.textTheme.labelMedium!.fontSize,
                color: theme.colorScheme.outline,
              ),
            ),
          if (item.viewAt != null)
            Padding(
              padding: const EdgeInsets.only(right: 29),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  DateFormatUtils.chatFormat(item.viewAt!, isHistory: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: theme.textTheme.labelMedium!.fontSize,
                    color: theme.colorScheme.outline,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> onPushHistory(HistoryItemModel item) async {
  final business = item.history.business;
  if (business?.contains('article') == true) {
    PageUtils.toDupNamed(
      RouteId.articlePage,
      parameters: {
        'id': business == 'article-list'
            ? '${item.history.cid}'
            : '${item.history.oid}',
        'type': 'read',
        if (item.title?.isNotEmpty == true) 'title': item.title ?? '—',
        if (item.cover?.isNotEmpty == true) 'cover': item.cover!,
      },
    );
  } else if (business == 'live') {
    // 未开播的直播间已降级为聊天室，可直接进入
    PageUtils.toLiveRoom(item.history.oid);
  } else if (business == 'pgc') {
    PageUtils.viewPgc(epId: item.history.epid, progress: item.playbackProgress);
  } else if (business == 'cheese') {
    if (item.uri?.isNotEmpty == true) {
      PageUtils.viewPgcFromUri(
        item.uri!,
        isPgc: false,
        aid: item.history.oid,
        progress: item.playbackProgress,
      );
    }
  } else {
    final aid = item.history.oid!;
    final bvid = item.history.bvid ?? IdUtils.av2bv(aid);
    int? cid = item.history.cid;
    Dimension? dimension;
    if (cid == null) {
      if (await resolveVideoPart(
            aid: aid,
            bvid: bvid,
            part: item.history.page,
          )
          case final res?) {
        cid = res.cid;
        dimension = res.dimension;
      }
    }
    if (cid != null) {
      // TODO: dimension
      PageUtils.toVideoPage(
        aid: aid,
        bvid: bvid,
        cid: cid,
        cover: item.cover,
        title: item.title,
        dimension: dimension,
        progress: item.playbackProgress,
      );
    }
  }
}

extension on HistoryItemModel {
  Widget? get label => isFav == 1
      ? PBadge(
          text: tr('models_new.history.list.text_471dd4d7'),
          top: 6.0,
          right: 6.0,
          type: .gray,
        )
      : badge?.isNotEmpty == true
      ? PBadge(
          text: badge,
          top: 6.0,
          right: 6.0,
          type: history.business == 'live' && liveStatus != 1
              ? .gray
              : .primary,
        )
      : null;

  Iterable<Widget> progressIndicator(ColorScheme colorScheme) => watchProgress(
    colors: colorScheme,
    progress: progress,
    duration: duration,
    completed: tr('models_new.history.list.text_4715b1c2'),
    showUnstarted: true,
  );
}
