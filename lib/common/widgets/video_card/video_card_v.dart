import 'dart:math';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/common/widgets/video_card/statistics.dart';
import 'package:pilinarafuture/common/widgets/video_popup_menu.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/people/presentation/remarks.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/router/route_link.dart';
import 'package:pilinarafuture/routes/video/[bvid]/params.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/extension/dimension_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

// 视频卡片 - 垂直布局
class VideoCardV extends StatelessWidget {
  static const _radius = Radius.circular(6);
  static const _borderRadius = BorderRadius.all(_radius);
  static const coverRadius = BorderRadius.vertical(top: _radius);
  static const shape = RoundedRectangleBorder(borderRadius: _borderRadius);

  static const _contentInsets = EdgeInsets.fromLTRB(6, 5, 6, 5);

  final BaseRcmdVideoItemModel videoItem;

  /// The grid already knows this. Standalone cards can use parent constraints.
  final double? tileWidth;
  final VoidCallback? onRemove;

  const VideoCardV({
    super.key,
    required this.videoItem,
    this.tileWidth,
    this.onRemove,
  });

  Future<void> onPushDetail() async {
    switch (videoItem.goto) {
      case 'bangumi':
        openSeries(epId: videoItem.param!);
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
          if (await resolveVideoPart(aid: videoItem.aid, bvid: bvid)
              case final res?) {
            cid = res.cid;
            dimension = res.dimension;
          }
        }
        if (cid != null) {
          openVideo(
            aid: videoItem.aid,
            bvid: bvid,
            cid: cid,
            cover: videoItem.cover,
            title: videoItem.title,
            isVertical: isVertical,
            dimension: dimension,
          );
        }
        break;
      // 动态
      case 'picture':
        try {
          nav.links.routeUrl(videoItem.uri!);
        } catch (err) {
          SmartDialog.showToast(err.toString());
        }
        break;
      default:
        if (videoItem.uri?.isNotEmpty == true) {
          nav.links.routeUrl(videoItem.uri!);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = tileWidth;
    return width == null
        ? LayoutBuilder(builder: (context, box) => _card(context, box.maxWidth))
        : _card(context, width);
  }

  Widget _card(BuildContext context, double width) {
    final margin = CardTheme.of(context).margin ?? const EdgeInsets.all(4);
    final coverWidth = max(0.0, width - margin.horizontal);
    final coverHeight = coverWidth / Style.aspectRatio;

    void onLongPress() => imageSaveDialog(
      context,
      title: videoItem.title,
      cover: videoItem.cover,
      bvid: videoItem.bvid,
    );
    final flight = VideoCardFlight(context, videoItem.cover);
    return routeLink(
      () => videoItem.goto == 'av' && videoItem.bvid != null
          ? videoAddress(bvid: videoItem.bvid!, cid: videoItem.cid)
          : null,
      flight.tap(onPushDetail)!,
      (follow) => Card(
        shape: shape,
        margin: margin,
        semanticContainer: false,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The body and menu hit-test independently on the same ink surface.
            InkWell(
              onTap: follow,
              onLongPress: onLongPress,
              onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
              borderRadius: _borderRadius,
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  SizedBox(
                    width: coverWidth,
                    height: coverHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      clipBehavior: Clip.none,
                      children: [
                        flight.cover(
                          NetworkImgLayer(
                            src: videoItem.cover,
                            width: coverWidth,
                            height: coverHeight,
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
                        if (videoItem case RcmdVideoItemAppModel(:final canPlay)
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
                    ),
                  ),
                  _content(context, coverWidth),
                ],
              ),
            ),
            if (videoItem.goto == 'av')
              Positioned(
                right: 0,
                bottom: -2,
                width: VideoPopupMenu.extent,
                height: VideoPopupMenu.extent,
                child: VideoPopupMenu(
                  videoItem: videoItem,
                  onRemove: onRemove,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, double width) {
    final menuInset = videoItem.goto == 'av'
        ? VideoPopupMenu.extent - _contentInsets.right
        : 0.0;
    final theme = Theme.of(context);
    final owner = remarkedName(
      videoItem.owner.mid,
      videoItem.owner.name ?? '—',
    );
    final showReason =
        (videoItem.rcmdReason != null || videoItem.isFollowed) &&
        prefs.read(K.showRcmdReason);
    final labels = <PBadge>[
      if (videoItem.goto == 'bangumi' && videoItem.pgcBadge?.isNotEmpty == true)
        _label(videoItem.pgcBadge!, outlined: true),
      if (showReason && videoItem.rcmdReason?.isNotEmpty == true)
        _label(videoItem.rcmdReason!),
      if (videoItem.goto == 'picture')
        _label(
          tr('common.widgets.video_card.video_card_v.text_780353e5'),
          outlined: true,
        ),
      if (showReason && videoItem.isFollowed)
        _label(tr('common.widgets.video_card.video_card_v.text_9fe1d0c9')),
    ];
    final ownerText = Text(
      owner,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      semanticsLabel: tr(
        'common.widgets.video_card.video_card_v.text_92087ef3',
        [owner],
      ),
      style: TextStyle(
        height: 1.5,
        fontSize: theme.textTheme.labelMedium!.fontSize,
        color: theme.colorScheme.outline,
      ),
    );
    return Expanded(
      child: Padding(
        padding: _contentInsets,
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
            VideoStatistics(
              views: videoItem.stat.view,
              danmaku: videoItem.stat.danmu,
              compact: true,
              showDanmaku: videoItem.goto != 'picture',
              published: videoItem is RcmdVideoItemModel
                  ? DateFormatUtils.dateFormat(
                      videoItem.pubdate,
                      short: shortFormat,
                      long: longFormat,
                      showYesterdayTime: false,
                    )
                  : null,
            ),
            Padding(
              padding: EdgeInsets.only(right: menuInset),
              child: labels.isEmpty
                  ? ownerText
                  : _withLabels(
                      context,
                      ownerText,
                      labels,
                      max(0.0, width - _contentInsets.horizontal - menuInset),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _withLabels(
    BuildContext context,
    Text ownerText,
    List<PBadge> labels,
    double width,
  ) {
    final available = width * .62;
    final minimum = MediaQuery.textScalerOf(context).scale(11) * 3.25 + 8;
    final natural = max(
      available,
      labels.length * (minimum + 2) - 2,
    );
    return Row(
      spacing: 2,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: available),
          // A paragraph narrower than its ellipsis can turn
          // completely blank. Truncate long reasons first,
          // then fit just the badges when text is enlarged.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: natural,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 2,
                children: [
                  for (final label in labels) Flexible(child: label),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: ownerText),
      ],
    );
  }

  static PBadge _label(String text, {bool outlined = false}) => PBadge(
    text: text,
    isStack: false,
    size: .small,
    type: outlined ? .line_primary : .secondary,
    fontSize: outlined ? 9 : 11,
    maxLines: 1,
  );

  static final shortFormat = DateFormat('M-d');
  static final longFormat = DateFormat('yy-M-d');
}
