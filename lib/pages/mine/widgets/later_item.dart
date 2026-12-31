import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/models_new/later/list.dart';
import 'package:pilinarafuture/pages/later/widgets/video_card_h_later.dart'
    show onPushLater;
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:material_ui/material_ui.dart';

/// 稍后再看快捷卡片（我的页横向列表）
class MineLaterItem extends StatelessWidget {
  const MineLaterItem({super.key, required this.item, required this.onPop});

  final LaterItemModel item;
  final VoidCallback onPop;

  static const double _cardWidth = 180.0;
  static const double _cardHeight = 110.0;

  @override
  Widget build(BuildContext context) {
    final flight = VideoCardFlight(context, item.pic);
    final theme = Theme.of(context);
    final hasDuration = item.duration != null && item.duration != 0;

    return GestureDetector(
      onTap: flight.tap(() => onPushLater(item).whenComplete(onPop)),
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.all(Radius.circular(12)),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.onInverseSurface.withValues(
                    alpha: 0.4,
                  ),
                  offset: const Offset(6, -8),
                  blurRadius: 0.0,
                  spreadRadius: 0.0,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(12)),
              child: SizedBox(
                width: _cardWidth,
                height: _cardHeight,
                child: Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    flight.cover(
                      NetworkImgLayer(
                        src: item.pic,
                        width: _cardWidth,
                        height: _cardHeight,
                      ),
                    ),
                    // 右上角：充电专属 / 合作 / pgc / 课堂
                    ?item.label,
                    // 右下角：进度（只显示角标文字，无进度条）
                    if (hasDuration)
                      PBadge(
                        text: item.progress == -1
                            ? tr('pages.mine.widgets.later_item.text_4715b1c2')
                            : item.progress == null || item.progress == 0
                            ? DurationUtils.formatDuration(item.duration)
                            : '${DurationUtils.formatDuration(item.progress)}/${DurationUtils.formatDuration(item.duration)}',
                        right: 6.0,
                        bottom: 6.0,
                        type: PBadgeType.gray,
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: _cardWidth,
            child: Text(
              ' ${item.title ?? ''}',
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: theme.textTheme.bodySmall,
            ),
          ),
          SizedBox(
            width: _cardWidth,
            child: Text(
              ' ${item.owner?.name ?? ''}',
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: theme.textTheme.labelSmall!.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
