import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';

class SearchActivityItem extends StatelessWidget {
  const SearchActivityItem({super.key, required this.item});

  final SearchActivity item;

  @override
  Widget build(BuildContext context) {
    final flight = VideoCardFlight(context, item.cover);
    final colorScheme = ColorScheme.of(context);
    void onLongPress() =>
        imageSaveDialog(context, title: item.title, cover: item.cover);
    return Material(
      type: .transparency,
      child: Column(
        children: [
          InkWell(
            onTap: flight.tap(() => nav.links.routeUrl(item.url)),
            onLongPress: PlatformUtils.isMobile ? onLongPress : null,
            onSecondaryTap: PlatformUtils.isDesktop ? onLongPress : null,
            child: Padding(
              padding: const .symmetric(horizontal: 12, vertical: 5),
              child: Row(
                spacing: 10,
                crossAxisAlignment: .start,
                children: [
                  Stack(
                    clipBehavior: .none,
                    children: [
                      flight.cover(
                        NetworkImgLayer(
                          src: item.cover,
                          width: 160,
                          height: 100,
                        ),
                      ),
                      if (item.status == 1)
                        PBadge(
                          text: tr(
                            'pages.search_panel.all.widgets.activity.text_e472b37c',
                          ),
                          top: 6.0,
                          right: 6.0,
                        ),
                    ],
                  ),
                  Expanded(
                    child: Column(
                      spacing: 4,
                      crossAxisAlignment: .start,
                      children: [
                        Text(item.title!),
                        if (item.desc != null)
                          Text(
                            item.desc!,
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.outline,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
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
