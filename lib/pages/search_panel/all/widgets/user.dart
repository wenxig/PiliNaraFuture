import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_h.dart'
    show pushVideoH;
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

const _kItemWidth = 140.0;
const _kItemHeight = _kItemWidth / Style.aspectRatio16x9;
const _kRadius = Radius.circular(6);
const _kBorderRadius = BorderRadius.all(_kRadius);

class SearchAllUserItem extends StatelessWidget {
  const SearchAllUserItem({super.key, required this.item});

  final SearchUser item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    final descStyle = TextStyle(color: colorScheme.outline, fontSize: 12.5);
    return Material(
      type: .transparency,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          InkWell(
            onTap: () => nav.space(item.mid),
            child: Padding(
              padding: const .symmetric(horizontal: 12, vertical: 5),
              child: Row(
                spacing: 10,
                children: [
                  PendantAvatar(
                    mid: item.mid,
                    item.upic,
                    size: 50,
                    liveBottom: -3,
                    liveFontSize: 11,
                    officialType: item.officialVerify?.type,
                    roomId: item.isLive == 1 ? item.roomId : null,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .start,
                      children: [
                        Row(
                          spacing: 6,
                          children: [
                            Flexible(child: Text(item.uname!)),
                            BiliUtils.levelPicture(
                              item.level!,
                              isSeniorMember: item.isSeniorMember == 1,
                              height: 11,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text.rich(
                          TextSpan(
                            text: tr(
                              'pages.search_panel.all.widgets.user.text_a6efe433',
                              [
                                NumUtils.numFormat(item.fans),
                                NumUtils.numFormat(item.videos),
                              ],
                            ),
                            children: item.officialVerify?.desc != null
                                ? [
                                    TextSpan(
                                      text: '    ${item.officialVerify!.desc}',
                                    ),
                                  ]
                                : null,
                          ),
                          maxLines: 1,
                          style: descStyle,
                          overflow: .ellipsis,
                        ),
                        if (item.usign case final sign? when sign.isNotEmpty)
                          Text(
                            sign,
                            maxLines: 1,
                            style: descStyle,
                            overflow: .ellipsis,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (item.res case final list? when list.isNotEmpty)
            Padding(
              padding: const .only(top: 5),
              child: SizedBox(
                height:
                    _kItemHeight + MediaQuery.textScalerOf(context).scale(60),
                child: ListView.builder(
                  itemCount: list.length,
                  scrollDirection: .horizontal,
                  itemExtent: _kItemWidth + 10,
                  padding: const .only(left: 12),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemBuilder: (context, index) {
                    final video = list[index];
                    return _buildVideoItem(
                      context,
                      colorScheme,
                      index == list.length - 1
                          ? const .only(right: 12)
                          : const .only(right: 10),
                      video,
                    );
                  },
                ),
              ),
            ),
          Divider(
            height: 14,
            color: colorScheme.outline.withValues(alpha: 0.1),
          ),
        ],
      ),
    );
  }
}

Widget _buildVideoItem(
  BuildContext context,
  ColorScheme colorScheme,
  EdgeInsets padding,
  SearchVideoItemModel video,
) {
  final flight = VideoCardFlight(context, video.cover);
  void onLongPress() => imageSaveDialog(
    context,
    title: video.title,
    cover: video.cover,
    aid: video.aid,
    bvid: video.bvid,
  );
  return Padding(
    padding: padding,
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: PressTarget(
        behavior: .opaque,
        onTap: flight.tap(() => pushVideoH(video)),
        onLongPress: PlatformUtils.isMobile
            ? () {
                PlatformUtils.isIOS
                    ? HapticFeedback.heavyImpact()
                    : HapticFeedback.vibrate();
                onLongPress();
              }
            : null,
        onSecondaryTap: PlatformUtils.isDesktop ? onLongPress : null,
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Stack(
              clipBehavior: .none,
              children: [
                flight.cover(
                  NetworkImgLayer(
                    src: video.cover,
                    width: _kItemWidth,
                    height: _kItemHeight,
                    borderRadius: _kBorderRadius,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    alignment: .bottomLeft,
                    padding: const .fromLTRB(8, 6, 8, 4),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: .bottomCenter,
                        end: .topCenter,
                        colors: [Colors.black54, Colors.transparent],
                      ),
                      borderRadius: .vertical(bottom: _kRadius),
                    ),
                    child: Row(
                      crossAxisAlignment: .end,
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        StatWidget(
                          type: .play,
                          value: video.stat.view,
                          color: Colors.white,
                        ),
                        Text(
                          DurationUtils.formatDuration(video.duration),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                video.title,
                maxLines: 2,
                overflow: .ellipsis,
                style: const TextStyle(height: 1.4, fontSize: 12.5),
              ),
            ),
            Text(
              DateFormatUtils.dateFormat(video.pubdate),
              style: TextStyle(color: colorScheme.outline, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
