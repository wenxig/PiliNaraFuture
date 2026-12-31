import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space_fav/list.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class MemberFavItem extends StatelessWidget {
  const MemberFavItem(this.item, {super.key});

  final SpaceFavItemModel item;

  @override
  Widget build(BuildContext context) {
    void onLongPress() =>
        imageSaveDialog(context, title: item.title, cover: item.cover);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () {
          nav.open(
            RouteId.favDetail,
            parameters: {
              'mediaId': item.mediaId.toString(),
              'heroTag': Utils.makeHeroTag(item.mediaId),
            },
          );
        },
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
              NetworkImgLayer(src: item.cover, width: 160, height: 100),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Text(
                      tr('pages.member_home.widgets.fav_item.text_5d4b6ba1', [
                        item.count,
                        item.isPublic == 1
                            ? tr(
                                'pages.member_home.widgets.fav_item.argument_412677b5',
                              )
                            : tr(
                                'pages.member_home.widgets.fav_item.argument_7a73baf0',
                              ),
                      ]),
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
