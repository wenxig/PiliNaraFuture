import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

class SearchArticleItem extends StatelessWidget {
  const SearchArticleItem({super.key, required this.item});

  final SearchArticleItemModel item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = TextStyle(
      fontSize: theme.textTheme.labelSmall!.fontSize,
      color: theme.colorScheme.outline,
    );
    void onLongPress() => imageSaveDialog(
      context,
      title: item.title.map((item) => item.text).join(),
      cover: item.imageUrls?.firstOrNull,
    );
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => nav.open<void>(
          RouteId.articlePage,
          parameters: {'id': '${item.id}', 'type': 'read'},
        ),
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Style.safeSpace,
            vertical: 5,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (item.imageUrls?.isNotEmpty == true)
                AspectRatio(
                  aspectRatio: Style.aspectRatio,
                  child: LayoutBuilder(
                    builder: (context, boxConstraints) {
                      double maxWidth = boxConstraints.maxWidth;
                      double maxHeight = boxConstraints.maxHeight;
                      return NetworkImgLayer(
                        width: maxWidth,
                        height: maxHeight,
                        src: item.imageUrls?.firstOrNull,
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
                    ExpandedCardTitle(
                      child: Text.rich(
                        overflow: TextOverflow.ellipsis,
                        TextSpan(
                          children: item.title
                              .map(
                                (e) => TextSpan(
                                  text: e.text,
                                  style: TextStyle(
                                    color: e.isEm
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        DateFormatUtils.dateFormat(item.pubTime),
                        style: textStyle,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (item.view != null)
                            Text(
                              tr(
                                'pages.search_panel.article.widgets.item.text_25d56aa6',
                                [NumUtils.numFormat(item.view)],
                              ),
                              style: textStyle,
                            ),
                          if (item.view != null && item.reply != null)
                            Text(' • ', style: textStyle),
                          if (item.reply != null)
                            Text(
                              tr(
                                'pages.search_panel.article.widgets.item.text_5bb46280',
                                [NumUtils.numFormat(item.reply)],
                              ),
                              style: textStyle,
                            ),
                        ],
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
