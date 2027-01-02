import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/video_progress_indicator.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/common/widgets/video_popup_menu.dart';
import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/extension/dimension_ext.dart';

// 视频卡片 - 水平布局
class VideoCardHMemberVideo extends StatelessWidget {
  const VideoCardHMemberVideo({
    super.key,
    required this.videoItem,
    this.onTap,
    this.bvid,
    this.fromViewAid,
  });
  final SpaceArchiveItem videoItem;
  final VoidCallback? onTap;
  final dynamic bvid;
  final String? fromViewAid;

  @override
  Widget build(BuildContext context) {
    final flight = VideoCardFlight(context, videoItem.cover);
    final theme = Theme.of(context);
    void onLongPress() => imageSaveDialog(
      context,
      title: videoItem.title,
      cover: videoItem.cover,
      bvid: videoItem.bvid,
    );
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          InkWell(
            onLongPress: onLongPress,
            onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
            onTap: flight.tap(
              onTap ??
                  () {
                    final isPgc = videoItem.isPgc == true;
                    final isPugv = videoItem.isPugv == true;
                    if ((isPgc || isPugv) &&
                        videoItem.uri?.isNotEmpty == true) {
                      if (openSeriesLink(
                        videoItem.uri!,
                        isPgc: isPgc,
                      )) {
                        return;
                      }
                    }
                    if (videoItem.bvid == null || videoItem.cid == null) {
                      return;
                    }
                    bool isVertical = false;
                    if (videoItem.uri case final uri?) {
                      isVertical = uri.isVerticalFromUri;
                    }
                    openVideo(
                      bvid: videoItem.bvid,
                      cid: videoItem.cid!,
                      cover: videoItem.cover,
                      title: videoItem.title,
                      isVertical: isVertical,
                    );
                  },
            ),
            child: Padding(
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
                        final double maxWidth = boxConstraints.maxWidth;
                        final double maxHeight = boxConstraints.maxHeight;
                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            flight.cover(
                              NetworkImgLayer(
                                src: videoItem.cover,
                                width: maxWidth,
                                height: maxHeight,
                              ),
                            ),
                            if (fromViewAid == videoItem.param)
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                    borderRadius: Style.mdRadius,
                                    color: Colors.black54,
                                  ),
                                  child: Center(
                                    child: Text(
                                      tr(
                                        'pages.member_video.widgets.video_card_h_member_video.text_8072653a',
                                      ),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        letterSpacing: 5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            if (videoItem.badges?.isNotEmpty == true)
                              PBadge(
                                text: videoItem.badges!
                                    .map((item) => item.text)
                                    .join('|'),
                                right: 6.0,
                                top: 6.0,
                                type: videoItem.badges!.first.text == '充电专属'
                                    ? PBadgeType.error
                                    : PBadgeType.primary,
                              ),
                            if (videoItem.history case final history?
                                when (history.duration ?? 0) > 0 &&
                                    history.progress != null) ...[
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: VideoProgressIndicator(
                                  color: theme.colorScheme.primary,
                                  backgroundColor:
                                      theme.colorScheme.secondaryContainer,
                                  progress:
                                      (history.progress! / history.duration!)
                                          .clamp(0.0, 1.0),
                                ),
                              ),
                              PBadge(
                                text: history.progress! >= history.duration!
                                    ? tr(
                                        'pages.member_video.widgets.video_card_h_member_video.text_4715b1c2',
                                      )
                                    : '${DurationUtils.formatDuration(history.progress)}/${DurationUtils.formatDuration(history.duration)}',
                                right: 6,
                                bottom: 6,
                                type: PBadgeType.gray,
                              ),
                            ] else if (videoItem.duration > 0)
                              PBadge(
                                text: DurationUtils.formatDuration(
                                  videoItem.duration,
                                ),
                                right: 6.0,
                                bottom: 6.0,
                                type: PBadgeType.gray,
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
          ),
          Positioned(
            bottom: 0,
            right: 12,
            width: VideoPopupMenu.extent,
            height: VideoPopupMenu.extent,
            child: VideoPopupMenu(videoItem: videoItem),
          ),
        ],
      ),
    );
  }

  Widget content(BuildContext context, ThemeData theme) {
    final isCurr =
        fromViewAid == videoItem.param ||
        (videoItem.bvid != null && videoItem.bvid == bvid);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExpandedCardTitle(
            child: Text(
              videoItem.title,
              textAlign: TextAlign.start,
              style: TextStyle(
                fontWeight: isCurr ? FontWeight.bold : null,
                fontSize: theme.textTheme.bodyMedium!.fontSize,
                height: 1.42,
                letterSpacing: 0.3,
                color: isCurr ? theme.colorScheme.primary : null,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            videoItem.season != null
                ? DateFormatUtils.dateFormat(videoItem.season!.mtime)
                : videoItem.publishTimeText ?? '',
            maxLines: 1,
            style: TextStyle(
              fontSize: 12,
              height: 1,
              color: theme.colorScheme.outline,
              overflow: TextOverflow.clip,
            ),
          ),
          const SizedBox(height: 3),
          Padding(
            padding: const EdgeInsets.only(right: VideoPopupMenu.extent),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  StatWidget(type: StatType.play, value: videoItem.stat.view),
                  StatWidget(
                    type: StatType.danmaku,
                    value: videoItem.stat.danmu,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
