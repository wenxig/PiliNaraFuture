import 'dart:math';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/features/video/application/media_queue.dart';
import 'package:pilinarafuture/features/video/presentation/episode_offsets.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/models/common/list_order.dart';
import 'package:pilinarafuture/models_new/media_list/media_list.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/pages/common/slide/common_slide_page.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

class MediaListPanel extends CommonSlidePage {
  const MediaListPanel({
    super.key,
    required this.queue,
    required this.onChangeEpisode,
    this.panelTitle,
    required this.onReverse,
    this.onDelete,
  });

  final MediaQueue queue;
  final Future<bool> Function(BaseEpisodeItem episode, {bool manual})
  onChangeEpisode;
  final String? panelTitle;
  final VoidCallback onReverse;
  final ValueChanged<MediaListItemModel>? onDelete;

  @override
  State<MediaListPanel> createState() => _MediaListPanelState();
}

class _MediaListPanelState extends State<MediaListPanel>
    with CommonSlideMixin, ScrollOffsetMixin {
  @override
  final scrollController = ScrollController();
  @override
  int get itemIndex {
    final bvid = widget.queue.current();
    return max(
      0,
      widget.queue.window.peek().items.indexWhere((item) => item.bvid == bvid),
    );
  }

  @override
  int get itemCount => widget.queue.window.peek().items.length;
  MediaRows? _prefetched;

  @override
  double get rowExtent {
    // At most five lines: title, two lines of counts or intro, and author.
    final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
    return EpisodeLayout.single + 110 * max(0.0, scale - 1);
  }

  @override
  void initState() {
    super.initState();
    if (itemIndex > 0) {
      WidgetsBinding.instance.addPostFrameCallback(jumpToCurrent);
    }
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget buildPage() {
    return Material(
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 45),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outline.withValues(alpha: 0.1),
                ),
              ),
            ),
            child: Row(
              children: [
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    widget.panelTitle ??
                        tr('pages.video.medialist.view.text_5d2cb017'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
                iconButton(
                  iconSize: 20,
                  tooltip: widget.queue.window.peek().order.label,
                  icon: switch (widget.queue.window.peek().order) {
                    ListOrder.desc => const Icon(MdiIcons.sortDescending),
                    ListOrder.shuffle => const Icon(Icons.shuffle),
                    _ => const Icon(MdiIcons.sortAscending),
                  },
                  onPressed: () {
                    if (!finishRoute(context)) return;
                    widget.onReverse();
                  },
                ),
                iconButton(
                  iconSize: 20,
                  tooltip: tr('pages.video.medialist.view.tooltip_3fd47edc'),
                  icon: const Icon(Icons.close),
                  onPressed: () => finishRoute(context),
                ),
                const SizedBox(width: 14),
              ],
            ),
          ),
          Expanded(child: buildList()),
        ],
      ),
    );
  }

  @override
  Widget buildList() => LayoutBuilder(
    builder: (context, constraints) {
      final coverWidth = min(160.0, max(0.0, constraints.maxWidth - 34) * .46);
      final extent = rowExtent;
      return SignalBuilder(
        builder: (context) {
          final view = widget.queue.window.value;
          final items = view.items;
          final bvid = widget.queue.current();
          final list = CustomScrollView(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(
                  top: EpisodeLayout.top,
                  bottom:
                      MediaQuery.viewPaddingOf(context).bottom +
                      EpisodeLayout.bottom,
                ),
                sliver: SliverFixedExtentList.builder(
                  itemExtent: extent,
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    if (index == items.length - 1 &&
                        view.hasNext &&
                        !identical(_prefetched, items)) {
                      _prefetched = items;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted &&
                            identical(
                              items,
                              widget.queue.window.peek().items,
                            )) {
                          widget.queue.next();
                        }
                      });
                    }
                    final item = items[index];
                    return _buildItem(
                      item,
                      item.bvid == bvid,
                      widget.onDelete != null &&
                          items.length > 1 &&
                          item.bvid != bvid,
                      coverWidth,
                    );
                  },
                ),
              ),
            ],
          );
          return widget.queue.withCurrent && !view.order.isShuffle
              ? AppRefresh(onRefresh: widget.queue.previous, child: list)
              : list;
        },
      );
    },
  );

  Widget _buildItem(
    MediaListItemModel item,
    bool isCurr,
    bool showDelBtn,
    double coverWidth,
  ) {
    void onLongPress() => imageSaveDialog(
      context,
      title: item.title,
      cover: item.cover,
      aid: item.aid,
      bvid: item.bvid,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () {
            if (item.type != 2) {
              SmartDialog.showToast(
                tr('pages.video.medialist.view.showtoast_1536844e'),
              );
              return;
            }
            if (!finishRoute(context)) return;
            widget.onChangeEpisode(item, manual: true);
          },
          onLongPress: onLongPress,
          onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        NetworkImgLayer(
                          src: item.cover,
                          width: coverWidth,
                          height: 100,
                        ),
                        if (item.badge?.isNotEmpty == true)
                          PBadge(
                            text: item.badge,
                            right: 6.0,
                            top: 6.0,
                            type: switch (item.badge) {
                              '充电专属' => PBadgeType.error,
                              _ => PBadgeType.primary,
                            },
                          ),
                        PBadge(
                          text: DurationUtils.formatDuration(item.duration),
                          right: 6.0,
                          bottom: 6.0,
                          type: PBadgeType.gray,
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: isCurr ? FontWeight.bold : null,
                              color: isCurr ? theme.colorScheme.primary : null,
                            ),
                          ),
                          if (item.type == 24 &&
                              item.intro?.isNotEmpty == true) ...[
                            const SizedBox(height: 3),
                            Text(
                              item.intro!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ],
                          const Spacer(),
                          Padding(
                            padding: EdgeInsetsDirectional.only(
                              end: showDelBtn ? 36 : 0,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.upper?.name ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.colorScheme.outline,
                                  ),
                                ),
                                if (item.type == 2 && item.cntInfo != null) ...[
                                  const SizedBox(height: 3),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: StatWidget(
                                          type: StatType.play,
                                          value: item.cntInfo!.play,
                                        ),
                                      ),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: StatWidget(
                                          type: StatType.danmaku,
                                          value: item.cntInfo!.danmaku,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (showDelBtn)
                PositionedDirectional(
                  end: 12,
                  bottom: 0,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => showConfirmDialog(
                      context: context,
                      title: Text(
                        tr('pages.video.medialist.view.text_d0bf4b3a'),
                      ),
                      onConfirm: () => widget.onDelete!(item),
                    ),
                    onLongPress: () => widget.onDelete!(item),
                    child: Padding(
                      padding: const EdgeInsets.all(9),
                      child: Icon(
                        Icons.clear,
                        size: 18,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
