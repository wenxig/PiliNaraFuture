import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/video_progress_indicator.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/common/widgets/video_popup_menu.dart';
import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/features/people/presentation/remarks.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/horizontal_video_model.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/router/route_link.dart';
import 'package:pilinarafuture/routes/video/[bvid]/params.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

// 视频卡片 - 水平布局
class VideoCardH extends StatelessWidget {
  static final SetSignal<String> clickedBvids = SetSignal(<String>{});
  static const _menuSize = 29.0;

  const VideoCardH({
    super.key,
    required this.videoItem,
    this.onTap,
    this.onViewLater,
    this.onRemove,
    this.adaptive = false,
  });
  final HorizontalVideoModel videoItem;
  final VoidCallback? onTap;
  final ValueChanged<int>? onViewLater;
  final VoidCallback? onRemove;
  final bool adaptive;

  @override
  Widget build(BuildContext context) {
    void onLongPress() => imageSaveDialog(
      context,
      bvid: videoItem.bvid,
      title: videoItem.title,
      cover: videoItem.cover,
    );

    final theme = Theme.of(context);
    final flight = VideoCardFlight(context, videoItem.cover);
    return routeLink(
      () =>
          onTap == null &&
              videoItem.bvid != null &&
              videoItem.isLive != true &&
              videoItem.isPugv != true &&
              (videoItem.redirectUrl?.isEmpty ?? true)
          ? videoAddress(bvid: videoItem.bvid!, cid: videoItem.cid)
          : null,
      flight.tap(onTap ?? () => pushVideoH(videoItem))!,
      (follow) => Material(
        type: .transparency,
        child: Stack(
          clipBehavior: .none,
          children: [
            InkWell(
              onLongPress: onLongPress,
              onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
              onTap: follow,
              child: Padding(
                padding: const .symmetric(
                  horizontal: Style.safeSpace,
                  vertical: 5,
                ),
                child: Row(
                  crossAxisAlignment: .start,
                  children: [
                    AspectRatio(
                      aspectRatio: Style.aspectRatio,
                      child: LayoutBuilder(
                        builder: (context, boxConstraints) {
                          final double maxWidth = boxConstraints.maxWidth;
                          final double maxHeight = boxConstraints.maxHeight;

                          final progress = videoItem.progress;

                          return Stack(
                            clipBehavior: .none,
                            children: [
                              flight.cover(
                                NetworkImgLayer(
                                  src: videoItem.cover,
                                  width: maxWidth,
                                  height: maxHeight,
                                ),
                              ),
                              if (videoItem.badge case final badge?)
                                PBadge(
                                  text: badge,
                                  top: 6.0,
                                  right: 6.0,
                                  type: switch (badge) {
                                    '充电专属' => .error,
                                    _ => .primary,
                                  },
                                ),
                              if (progress != null && progress != 0) ...[
                                PBadge(
                                  text: progress == -1
                                      ? tr(
                                          'common.widgets.video_card.video_card_h.text_4715b1c2',
                                        )
                                      : '${DurationUtils.formatDuration(progress)}/${DurationUtils.formatDuration(videoItem.duration)}',
                                  right: 6,
                                  bottom: 8,
                                  type: .gray,
                                ),
                                Positioned(
                                  left: 0,
                                  bottom: 0,
                                  right: 0,
                                  child: VideoProgressIndicator(
                                    color: theme.colorScheme.primary,
                                    backgroundColor:
                                        theme.colorScheme.secondaryContainer,
                                    progress: progress == -1
                                        ? 1
                                        : progress / videoItem.duration,
                                  ),
                                ),
                              ] else if (videoItem.duration > 0)
                                PBadge(
                                  text: DurationUtils.formatDuration(
                                    videoItem.duration,
                                  ),
                                  right: 6.0,
                                  bottom: 6.0,
                                  type: .gray,
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    content(theme),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: 0,
              right: 12,
              width: _menuSize,
              height: _menuSize,
              child: VideoPopupMenu(
                iconSize: 17,
                videoItem: videoItem,
                onRemove: onRemove,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget content(ThemeData theme) {
    String pubdate = DateFormatUtils.dateFormat(videoItem.pubdate);
    if (pubdate != '') pubdate += '  ';
    return Expanded(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          if (videoItem.titleList?.isNotEmpty == true)
            ExpandedCardTitle(
              child: SignalBuilder(
                builder: (_) {
                  final key = videoItem.bvid ?? videoItem.aid?.toString();
                  final isClicked =
                      key != null && VideoCardH.clickedBvids.contains(key);
                  return Text.rich(
                    overflow: .ellipsis,
                    TextSpan(
                      children: videoItem.titleList!
                          .map(
                            (e) => TextSpan(
                              text: e.text,
                              style: TextStyle(
                                fontSize: theme.textTheme.bodyMedium!.fontSize,
                                height: 1.42,
                                letterSpacing: 0.3,
                                color: isClicked
                                    ? theme.colorScheme.outline
                                    : e.isEm
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  );
                },
              ),
            )
          else
            ExpandedCardTitle(
              child: SignalBuilder(
                builder: (_) {
                  final key = videoItem.bvid ?? videoItem.aid?.toString();
                  final isClicked =
                      key != null && VideoCardH.clickedBvids.contains(key);
                  return Text(
                    videoItem.title,
                    textAlign: .start,
                    style: TextStyle(
                      fontSize: theme.textTheme.bodyMedium!.fontSize,
                      height: 1.42,
                      letterSpacing: 0.3,
                      color: isClicked ? theme.colorScheme.outline : null,
                    ),
                    overflow: .ellipsis,
                  );
                },
              ),
            ),
          if (adaptive)
            _adaptiveMetadata(theme, pubdate)
          else ...[
            Text(
              "$pubdate${remarkedName(videoItem.owner.mid, videoItem.owner.name ?? '')}",
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                height: 1,
                color: theme.colorScheme.outline,
                overflow: .ellipsis,
              ),
            ),
            if (videoItem.isLive != true) ...[
              const SizedBox(height: 3),
              Padding(
                padding: const EdgeInsets.only(right: _menuSize),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      StatWidget(type: .play, value: videoItem.stat.view),
                      StatWidget(type: .danmaku, value: videoItem.stat.danmu),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _adaptiveMetadata(ThemeData theme, String pubdate) {
    final owner = remarkedName(videoItem.owner.mid, videoItem.owner.name ?? '');
    final play = NumUtils.numFormat(videoItem.stat.view);
    final danmaku = NumUtils.numFormat(videoItem.stat.danmu);
    return Padding(
      // 两行都避开右下角 29dp 菜单，并留 6dp 间隔。
      padding: const EdgeInsets.only(right: _menuSize + 6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final style = DefaultTextStyle.of(context).style.copyWith(
            fontSize: 12,
            fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
            letterSpacing: MediaQuery.maybeLetterSpacingOverrideOf(context),
            wordSpacing: MediaQuery.maybeWordSpacingOverrideOf(context),
            color: theme.colorScheme.outline,
          );
          double textWidth(String text) {
            final painter = TextPainter(
              text: TextSpan(text: text, style: style),
              textDirection: Directionality.of(context),
              textScaler: MediaQuery.textScalerOf(context),
              locale: Localizations.maybeLocaleOf(context),
              maxLines: 1,
            )..layout();
            final width = painter.didExceedMaxLines
                ? double.infinity
                : painter.width;
            painter.dispose();
            return width;
          }

          Widget stat(StatType type, String value) {
            final color = theme.colorScheme.outline.withValues(alpha: 0.8);
            return Row(
              mainAxisSize: .min,
              spacing: 2,
              children: [
                Icon(
                  type.iconData,
                  semanticLabel: type.label,
                  size: 13,
                  color: color,
                ),
                Flexible(
                  child: Text(
                    value,
                    style: style.copyWith(color: color),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                ),
              ],
            );
          }

          final fullOwner = '$pubdate$owner'.trimRight();
          final showDate = textWidth(fullOwner) <= constraints.maxWidth;
          // 每项含 13dp 图标、2dp 图文间隔，两项之间保持 8dp。
          final showDanmaku =
              30 + 8 + textWidth(play) + textWidth(danmaku) <=
              constraints.maxWidth;
          return Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                showDate ? fullOwner : owner,
                style: style.copyWith(height: 1),
                maxLines: 1,
                overflow: .ellipsis,
              ),
              if (videoItem.isLive != true && constraints.maxWidth >= 15) ...[
                const SizedBox(height: 3),
                Row(
                  spacing: 8,
                  children: [
                    Flexible(child: stat(.play, play)),
                    if (showDanmaku) stat(.danmaku, danmaku),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

Future<void> pushVideoH(
  HorizontalVideoModel videoItem, {
  String? coverTag,
}) async {
  if (videoItem.isPugv ?? false) {
    openSeries(course: true, seasonId: videoItem.seasonId);
    return;
  }

  if (videoItem.isLive ?? false) {
    if (videoItem.roomId case final roomId?) {
      nav.live(roomId);
    }
    return;
  }

  if (videoItem.redirectUrl?.isNotEmpty == true &&
      openSeriesLink(videoItem.redirectUrl!)) {
    return;
  }

  int? cid = videoItem.cid;
  Dimension? dimension = videoItem.dimension;
  if (cid == null) {
    if (await resolveVideoPart(
          aid: videoItem.aid,
          bvid: videoItem.bvid,
        )
        case final res?) {
      cid = res.cid;
      dimension = res.dimension;
    }
  }
  if (cid != null) {
    openVideo(
      bvid: videoItem.bvid,
      cid: cid,
      cover: videoItem.cover,
      coverTag: coverTag,
      title: videoItem.title,
      dimension: dimension,
    );
    final String? key = videoItem.bvid ?? videoItem.aid?.toString();
    if (key != null && key.isNotEmpty) {
      VideoCardH.clickedBvids.add(key);
    }
  }
}
