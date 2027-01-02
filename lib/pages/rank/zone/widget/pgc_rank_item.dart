import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_rank/pgc_rank_item_model.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';

class PgcRankItem extends StatelessWidget {
  const PgcRankItem({super.key, required this.item});

  final PgcRankItemModel item;

  @override
  Widget build(BuildContext context) {
    void onLongPress() =>
        showPgcCover(context, title: item.title, cover: item.cover);

    final flight = VideoCardFlight(context, item.cover);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: flight.tap(() {
          if (item.url != null) {
            nav.links.routeUrl(item.url!);
          }
        }),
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
                aspectRatio: Style.aspectRatio3x4,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return flight.cover(
                      NetworkImgLayer(
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                        src: item.cover,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(6),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(item.title!),
                    ),
                    if (item.newEp?.indexShow?.isNotEmpty == true) ...[
                      Text(
                        item.newEp!.indexShow!,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1,
                          color: Theme.of(context).colorScheme.outline,
                          overflow: TextOverflow.clip,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Row(
                      children: [
                        StatWidget(
                          type: StatType.play,
                          value: item.stat!.view,
                        ),
                        const SizedBox(width: 8),
                        StatWidget(
                          type: StatType.follow,
                          value: item.stat!.follow,
                        ),
                      ],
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
