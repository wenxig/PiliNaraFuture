import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_v.dart';
import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/models_new/member/coin_like_arc/item.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

class MemberCoinLikeItem extends StatelessWidget {
  final CoinLikeArcItem item;

  const MemberCoinLikeItem({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final flight = VideoCardFlight(context, item.cover);
    void onLongPress() => imageSaveDialog(
      context,
      title: item.title,
      cover: item.cover,
      aid: item.param,
    );
    return Card(
      child: InkWell(
        onTap: flight.tap(() async {
          if (item.isPgc == true) {
            if (item.uri?.isNotEmpty == true) {
              openSeriesLink(item.uri!);
            }
            return;
          }

          if (item.param != null) {
            final res = await resolveVideoPart(aid: item.param);
            final cid = res?.cid;
            if (cid != null) {
              openVideo(
                aid: int.parse(item.param!),
                cid: cid,
                cover: item.cover,
                title: item.title,
                dimension: res!.dimension,
              );
            }
          }
        }),
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        borderRadius: const .all(.circular(12)),
        child: Column(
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
                          src: item.cover,
                          width: maxWidth,
                          height: maxHeight,
                          borderRadius: const .vertical(top: .circular(12)),
                        ),
                      ),
                      if (item.isCooperation == true)
                        PBadge(
                          text: tr(
                            'pages.member_coin_arc.widgets.item.text_54af4ede',
                          ),
                          top: 6,
                          right: 6,
                        )
                      else if (item.isSteins == true)
                        PBadge(
                          text: tr(
                            'pages.member_coin_arc.widgets.item.text_49031a25',
                          ),
                          top: 6,
                          right: 6,
                        ),
                      if (item.duration != null && item.duration! > 0)
                        PBadge(
                          bottom: 6,
                          right: 6,
                          type: PBadgeType.gray,
                          text: DurationUtils.formatDuration(item.duration),
                        ),
                    ],
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 6, 0, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${item.title ?? '—'}\n',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        StatWidget(type: StatType.play, value: item.play),
                        const SizedBox(width: 8),
                        StatWidget(type: StatType.danmaku, value: item.danmaku),
                        const SizedBox(width: 6),
                        Text(
                          DateFormatUtils.dateFormat(
                            item.ctime,
                            short: VideoCardV.shortFormat,
                            long: VideoCardV.longFormat,
                          ),
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        const SizedBox(width: 6),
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
}
