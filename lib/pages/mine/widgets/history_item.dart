import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/common/widgets/video_card/watch_progress.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/pages/history/widgets/item.dart'
    show onPushHistory;

/// 观看记录快捷卡片（我的页横向列表）
class MineHistoryItem extends StatelessWidget {
  const MineHistoryItem({super.key, required this.item, required this.onPop});

  final HistoryItemModel item;
  final VoidCallback onPop;

  // 宽高比与 HistoryItem 大图区一致（16:10）
  static const double _cardWidth = 180.0;
  static const double _cardHeight = 110.0;

  bool get _isArticle => item.history.business?.contains('article') == true;

  bool get _isLive => item.history.business == 'live';

  bool get _isPgc => item.history.business == 'pgc';

  bool get _isCheese => item.history.business == 'cheese';

  bool get _isVideo => !_isArticle && !_isLive && !_isPgc && !_isCheese;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasDuration = item.hasDuration;
    final coverSrc = item.cover?.isNotEmpty == true
        ? item.cover
        : item.covers?.firstOrNull ?? '';
    final flight = VideoCardFlight(context, coverSrc);

    return PressTarget(
      onTap: flight.tap(() => onPushHistory(item).whenComplete(onPop)),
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
                        src: coverSrc,
                        width: _cardWidth,
                        height: _cardHeight,
                      ),
                    ),
                    // 右上角：直播状态 / 专栏 / 已收藏 / 角标
                    if (_isLive)
                      PBadge(
                        text: item.liveStatus == 1
                            ? tr(
                                'pages.mine.widgets.history_item.text_6c50a852',
                              )
                            : tr(
                                'pages.mine.widgets.history_item.text_56210666',
                              ),
                        top: 6.0,
                        right: 6.0,
                        type: item.liveStatus == 1
                            ? PBadgeType.primary
                            : PBadgeType.gray,
                      )
                    else if (_isArticle)
                      PBadge(
                        text: tr(
                          'pages.mine.widgets.history_item.text_a503c23f',
                        ),
                        top: 6.0,
                        right: 6.0,
                        type: PBadgeType.secondary,
                      )
                    else if (item.isFav == 1)
                      PBadge(
                        text: tr(
                          'pages.mine.widgets.history_item.text_471dd4d7',
                        ),
                        top: 6.0,
                        right: 6.0,
                        type: PBadgeType.gray,
                      )
                    else if (item.badge?.isNotEmpty == true)
                      PBadge(
                        text: item.badge,
                        top: 6.0,
                        right: 6.0,
                        type: PBadgeType.primary,
                      ),
                    // 右下角：视频进度（只显示角标文字，无进度条）
                    if (_isVideo && hasDuration)
                      ...watchProgress(
                        colors: theme.colorScheme,
                        progress: item.progress,
                        duration: item.duration,
                        compact: true,
                        showUnstarted: true,
                        completed: tr(
                          'pages.mine.widgets.history_item.text_4715b1c2',
                        ),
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
              ' ${item.authorName ?? item.showTitle ?? ''}',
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
