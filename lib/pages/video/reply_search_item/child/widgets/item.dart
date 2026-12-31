import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show SearchItem, SearchItemVideoSubType;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/models/common/reply/reply_search_type.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

class ReplySearchItem extends StatelessWidget {
  const ReplySearchItem({super.key, required this.item, required this.type});

  final SearchItem item;
  final ReplySearchType type;

  @override
  Widget build(BuildContext context) {
    String title = '';
    String cover = '';
    String? upNickname;
    String? category;
    int? duration;
    switch (type) {
      case ReplySearchType.video:
        if (item.video.type == SearchItemVideoSubType.UGC) {
          final ugc = item.video.ugc;
          title = ugc.title;
          cover = ugc.cover;
          upNickname = ugc.upNickname;
          duration = ugc.duration.toInt();
        } else {
          final pgc = item.video.pgc;
          title = pgc.title;
          cover = pgc.cover;
          category = pgc.category;
        }
      case ReplySearchType.article:
        final article = item.article;
        title = article.title;
        cover = article.covers.firstOrNull ?? '';
        upNickname = article.upNickname;
    }
    void onLongPress() => imageSaveDialog(context, title: title, cover: cover);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => finishRoute(context, (title: title, url: item.url)),
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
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
                    return Stack(
                      children: [
                        NetworkImgLayer(
                          src: cover,
                          width: boxConstraints.maxWidth,
                          height: boxConstraints.maxHeight,
                        ),
                        if (category != null)
                          PBadge(right: 6, top: 6, text: category),
                        if (duration != null)
                          PBadge(
                            right: 6,
                            bottom: 6,
                            text: DurationUtils.formatDuration(duration),
                            type: PBadgeType.gray,
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (upNickname != null)
                      Text(
                        tr(
                          'pages.video.reply_search_item.child.widgets.item.text_7731611f',
                          [upNickname],
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
