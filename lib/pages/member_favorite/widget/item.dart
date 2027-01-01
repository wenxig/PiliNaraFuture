import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/favorites/presentation/privacy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space_fav/list.dart';
import 'package:pilinarafuture/pages/subscription_detail/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class MemberFavItem extends StatelessWidget {
  const MemberFavItem({super.key, required this.item, this.onDelete});

  final SpaceFavItemModel item;
  final ValueChanged<bool?>? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void onLongPress() =>
        imageSaveDialog(context, title: item.title, cover: item.cover);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () async {
          if (item.state == 1) {
            // invalid
            return;
          }

          if (item.type == 0 || item.type == 11) {
            final isDeleted = await nav.open(
              RouteId.favDetail,
              parameters: {
                'mediaId': item.id.toString(),
                'heroTag': Utils.makeHeroTag(item.id),
              },
            );
            onDelete?.call(isDeleted);
          } else {
            SubDetailPage.toSubDetailPage(item.id!, subInfo: item);
          }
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
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AspectRatio(
                    aspectRatio: Style.aspectRatio,
                    child: LayoutBuilder(
                      builder: (context, constraints) => NetworkImgLayer(
                        src: item.cover,
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                      ),
                    ),
                  ),
                  if (item.type == 21)
                    PBadge(
                      right: 6,
                      top: 6,
                      text: tr(
                        'pages.member_favorite.widget.item.text_535af439',
                      ),
                    )
                  else if (item.type == 11)
                    PBadge(
                      right: 6,
                      top: 6,
                      text: tr(
                        'pages.member_favorite.widget.item.text_796d20e9',
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExpandedCardTitle(
                      child: Text(
                        item.title ?? '',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      item.type == 21 &&
                              (item.upper?.name == null ||
                                  MediaQuery.textScalerOf(context).scale(12) >
                                      17)
                          ? tr(
                              'pages.member_favorite.widget.item.text_b45db88a',
                              [item.mediaCount ?? '—'],
                            )
                          : item.type == 0
                          ? tr(
                              'pages.member_favorite.widget.item.text_5d4b6ba1',
                              [
                                item.mediaCount ?? '—',
                                folderPrivacy(item.attr),
                              ],
                            )
                          : item.type == 11
                          ? tr(
                              'pages.member_favorite.widget.item.text_5d4b6ba1',
                              [item.mediaCount ?? '—', item.upper?.name ?? '—'],
                            )
                          : item.type == 21
                          ? tr(
                              'pages.member_favorite.widget.item.text_a7b0e064',
                              [
                                item.upper?.name ?? '—',
                                item.mediaCount ?? '—',
                                NumUtils.numFormat(item.viewCount),
                              ],
                            )
                          : tr(
                              'pages.member_favorite.widget.item.text_b45db88a',
                              [item.mediaCount ?? '—'],
                            ),
                      maxLines: MediaQuery.textScalerOf(context).scale(12) > 17
                          ? 1
                          : 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.outline,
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
