import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/route_link.dart';
import 'package:pilinarafuture/routes/video/[bvid]/params.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/common/widgets/video_popup_menu.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/utils/app_scheme.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/extension/dimension_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/global_data.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

// 视频卡片 - 垂直布局
class VideoCardV extends StatelessWidget {
  static const _radius = Radius.circular(6);
  static const _borderRadius = BorderRadius.all(_radius);
  static const coverRadius = BorderRadius.vertical(top: _radius);
  static const shape = RoundedRectangleBorder(borderRadius: _borderRadius);

  final BaseRcmdVideoItemModel videoItem;
  final VoidCallback? onRemove;

  const VideoCardV({super.key, required this.videoItem, this.onRemove});

  Future<void> onPushDetail(String? tag) async {
    switch (videoItem.goto) {
      case 'bangumi':
        PageUtils.viewPgc(epId: videoItem.param!);
        break;
      case 'av':
        var bvid = videoItem.bvid ?? IdUtils.av2bv(videoItem.aid!);
        var cid = videoItem.cid;
        bool isVertical = false;
        Dimension? dimension;
        if (videoItem is RcmdVideoItemAppModel) {
          if (videoItem.uri case final uri?) {
            isVertical = uri.isVerticalFromUri;
          }
        }
        if (cid == null) {
          if (await SearchHttp.ab2cWithDimension(aid: videoItem.aid, bvid: bvid)
              case final res?) {
            cid = res.cid;
            dimension = res.dimension;
          }
        }
        if (cid != null) {
          PageUtils.toVideoPage(
            aid: videoItem.aid,
            bvid: bvid,
            cid: cid,
            cover: videoItem.cover,
            coverTag: tag,
            title: videoItem.title,
            isVertical: isVertical,
            dimension: dimension,
          );
        }
        break;
      // 动态
      case 'picture':
        try {
          PiliScheme.routePushFromUrl(videoItem.uri!);
        } catch (err) {
          SmartDialog.showToast(err.toString());
        }
        break;
      default:
        if (videoItem.uri?.isNotEmpty == true) {
          PiliScheme.routePushFromUrl(videoItem.uri!);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    void onLongPress() => imageSaveDialog(
      title: videoItem.title,
      cover: videoItem.cover,
      bvid: videoItem.bvid,
    );
    final tag = videoItem.goto == 'av'
        ? coverFlightTag(context, videoItem.cover)
        : null;
    return routeLink(
      () => videoItem.goto == 'av' && videoItem.bvid != null
          ? videoAddress(bvid: videoItem.bvid!, cid: videoItem.cid)
          : null,
      () => onPushDetail(tag),
      (follow) => Stack(
        clipBehavior: Clip.none,
        children: [
          Card(
            shape: shape,
            child: InkWell(
              onTap: follow,
              onLongPress: onLongPress,
              onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
              borderRadius: _borderRadius,
              child: Column(
                crossAxisAlignment: .start,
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
                            flightCover(
                              tag,
                              NetworkImgLayer(
                                src: videoItem.cover,
                                width: maxWidth,
                                height: maxHeight,
                                borderRadius: coverRadius,
                              ),
                            ),
                            if (videoItem.duration > 0)
                              PBadge(
                                bottom: 6,
                                right: 7,
                                size: .small,
                                type: .gray,
                                text: DurationUtils.formatDuration(
                                  videoItem.duration,
                                ),
                              ),
                            if (videoItem
                                case RcmdVideoItemAppModel(:final canPlay)
                                when canPlay != 1)
                              PBadge(
                                text: tr(
                                  'common.widgets.video_card.video_card_v.text_4997cd92',
                                ),
                                top: 6,
                                right: 6,
                                size: .small,
                                type: .error,
                                fontSize: 10,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  content(context),
                ],
              ),
            ),
          ),
          if (videoItem.goto == 'av')
            Positioned(
              right: 0,
              bottom: -2,
              width: 29,
              height: 29,
              child: VideoPopupMenu(
                iconSize: 17,
                videoItem: videoItem,
                onRemove: onRemove,
              ),
            ),
        ],
      ),
    );
  }

  Widget content(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Padding(
        padding: const .fromLTRB(6, 5, 6, 5),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Expanded(
              child: Text(
                videoItem.title,
                maxLines: 2,
                overflow: .ellipsis,
                style: const TextStyle(height: 1.38),
              ),
            ),
            videoStat(theme),
            Row(
              spacing: 2,
              children: [
                if (videoItem.goto == 'bangumi')
                  PBadge(
                    text: videoItem.pgcBadge,
                    isStack: false,
                    size: .small,
                    type: .line_primary,
                    fontSize: 9,
                  ),
                if (Pref.showRcmdReason && videoItem.rcmdReason != null)
                  PBadge(
                    text: videoItem.rcmdReason,
                    isStack: false,
                    size: .small,
                    type: .secondary,
                  ),
                if (videoItem.goto == 'picture')
                  PBadge(
                    text: tr(
                      'common.widgets.video_card.video_card_v.text_780353e5',
                    ),
                    isStack: false,
                    size: .small,
                    type: .line_primary,
                    fontSize: 9,
                  ),
                if (Pref.showRcmdReason && videoItem.isFollowed)
                  PBadge(
                    text: tr(
                      'common.widgets.video_card.video_card_v.text_9fe1d0c9',
                    ),
                    isStack: false,
                    size: .small,
                    type: .secondary,
                  ),
                Expanded(
                  flex: 1,
                  child: Text(
                    remarkedName(
                      videoItem.owner.mid,
                      videoItem.owner.name ?? '—',
                    ),
                    maxLines: 1,
                    overflow: .ellipsis,
                    semanticsLabel: tr(
                      'common.widgets.video_card.video_card_v.text_92087ef3',
                      [
                        remarkedName(
                          videoItem.owner.mid,
                          videoItem.owner.name ?? '—',
                        ),
                      ],
                    ),
                    style: TextStyle(
                      height: 1.5,
                      fontSize: theme.textTheme.labelMedium!.fontSize,
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ),
                if (videoItem.goto == 'av') const SizedBox(width: 15),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static final shortFormat = DateFormat('M-d');
  static final longFormat = DateFormat('yy-M-d');

  Widget videoStat(ThemeData theme) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatWidget(type: .play, value: videoItem.stat.view),
          if (videoItem.goto != 'picture') ...[
            const SizedBox(width: 4),
            StatWidget(type: .danmaku, value: videoItem.stat.danmu),
          ],
          if (videoItem is RcmdVideoItemModel) ...[
            const SizedBox(width: 6),
            Text.rich(
              maxLines: 1,
              TextSpan(
                style: TextStyle(
                  fontSize: theme.textTheme.labelSmall!.fontSize,
                  color: theme.colorScheme.outline.withValues(alpha: 0.8),
                ),
                text: DateFormatUtils.dateFormat(
                  videoItem.pubdate,
                  short: shortFormat,
                  long: longFormat,
                  showYesterdayTime: false,
                ),
              ),
            ),
            const SizedBox(width: 2),
          ],
        ],
      ),
    );
  }
}
