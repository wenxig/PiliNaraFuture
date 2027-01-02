import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

class SearchPgcItem extends StatelessWidget {
  const SearchPgcItem({super.key, required this.item});

  final SearchPgcItemModel item;

  @override
  Widget build(BuildContext context) {
    void onLongPress() => showPgcCover(
      context,
      title: item.title.map((item) => item.text).join(),
      cover: item.cover,
    );

    final flight = VideoCardFlight(context, item.cover);
    final ThemeData theme = Theme.of(context);
    const TextStyle style = TextStyle(fontSize: 13);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: flight.tap(() => openSeries(seasonId: item.seasonId)),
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
              Stack(
                clipBehavior: Clip.none,
                children: [
                  flight.cover(
                    NetworkImgLayer(width: 111, height: 148, src: item.cover),
                  ),
                  PBadge(
                    text: item.seasonTypeName,
                    top: 6.0,
                    right: 6.0,
                    bottom: null,
                    left: null,
                  ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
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
                    const SizedBox(height: 12),
                    Text(
                      tr('pages.search_panel.pgc.widgets.item.text_8f16d6a7', [
                        item.mediaScore?['score'],
                      ]),
                      style: style,
                    ),
                    Text.rich(
                      style: style,
                      TextSpan(
                        children: [
                          if (item.areas?.isNotEmpty == true)
                            TextSpan(text: '${item.areas!}  ·  '),
                          TextSpan(
                            text: DateFormatUtils.dateFormat(item.pubtime),
                          ),
                        ],
                      ),
                    ),
                    Text.rich(
                      style: style,
                      TextSpan(
                        children: [
                          if (item.styles?.isNotEmpty == true)
                            TextSpan(text: '${item.styles!}  ·  '),
                          if (item.indexShow?.isNotEmpty == true)
                            TextSpan(text: item.indexShow!),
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
