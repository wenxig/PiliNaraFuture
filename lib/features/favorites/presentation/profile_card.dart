import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';
import 'package:pilinarafuture/design/motion/press.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/presentation/navigation.dart';
import 'package:pilinarafuture/features/favorites/presentation/privacy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space_fav/list.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

class ProfileFolderCard extends StatelessWidget {
  const ProfileFolderCard({super.key, required this.item, this.onDelete})
    : summary = false;
  const ProfileFolderCard.summary(this.item, {super.key})
    : summary = true,
      onDelete = null;

  final SpaceFavItemModel item;
  final VoidCallback? onDelete;
  final bool summary;

  Future<void> _open() async {
    final id = summary ? item.mediaId ?? item.id : item.id ?? item.mediaId;
    if (id == null || item.state == 1) return;
    if (summary || item.type == 0 || item.type == 11) {
      final owner = activeAccounts.captureMain();
      final deleted = await openFolder(id);
      if (deleted == true && owner.current) onDelete?.call();
      return;
    }
    await openSubscription(id, subInfo: item);
  }

  String _subtitle(bool large) {
    final count = (summary ? item.count : item.mediaCount) ?? '—';
    String withDetail(String detail) =>
        tr('pages.member_favorite.widget.item.text_5d4b6ba1', [count, detail]);
    if (summary) {
      return withDetail(
        tr(item.isPublic == 1 ? 'favorites.private' : 'favorites.public'),
      );
    }
    final author = item.upper?.name;
    return switch (item.type) {
      0 => withDetail(folderPrivacy(item.attr)),
      11 => withDetail(author ?? '—'),
      21 when !large && author != null => tr(
        'pages.member_favorite.widget.item.text_a7b0e064',
        [
          author,
          count,
          NumUtils.numFormat(item.viewCount),
        ],
      ),
      _ => tr('pages.member_favorite.widget.item.text_b45db88a', [count]),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final large = MediaQuery.textScalerOf(context).scale(12) > 17;
    void onLongPress() =>
        imageSaveDialog(context, title: item.title, cover: item.cover);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: _open,
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        child: PressFeedback(
          enabled: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Style.safeSpace,
              vertical: 5,
            ),
            child: LayoutBuilder(
              builder: (_, bounds) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (summary)
                    NetworkImgLayer(
                      src: item.cover,
                      width: (bounds.maxWidth * .52).clamp(0, 160).toDouble(),
                      height: 100,
                    )
                  else
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: bounds.maxWidth * .56,
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AspectRatio(
                            aspectRatio: Style.aspectRatio,
                            child: LayoutBuilder(
                              builder: (context, constraints) =>
                                  NetworkImgLayer(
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
                          _subtitle(large),
                          maxLines: large ? 1 : 2,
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
        ),
      ),
    );
  }
}
