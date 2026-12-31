import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/pages/subscription_detail/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class SubItem extends StatelessWidget {
  final SubItemModel item;
  final VoidCallback cancelSub;
  const SubItem({super.key, required this.item, required this.cancelSub});

  @override
  Widget build(BuildContext context) {
    void onLongPress() =>
        imageSaveDialog(context, title: item.title, cover: item.cover);

    String heroTag = Utils.makeHeroTag(item.id);
    final label = item.type2Label;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => onPushSub(label, heroTag, item),
        onLongPress: onLongPress,
        onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: Style.aspectRatio,
                child: LayoutBuilder(
                  builder: (context, boxConstraints) {
                    double maxWidth = boxConstraints.maxWidth;
                    double maxHeight = boxConstraints.maxHeight;
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Hero(
                          tag: heroTag,
                          child: NetworkImgLayer(
                            src: item.cover,
                            width: maxWidth,
                            height: maxHeight,
                          ),
                        ),
                        PBadge(right: 6, top: 6, text: label),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              content(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget content(BuildContext context) {
    final theme = Theme.of(context);
    final style = TextStyle(fontSize: 13, color: theme.colorScheme.outline);
    return Expanded(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExpandedCardTitle(
                child: Text(
                  item.title ?? '—',
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                  style: const TextStyle(letterSpacing: 0.3),
                ),
              ),
              if (item.upper?.name != null)
                Text(
                  tr('pages.subscription.widgets.item.text_d40b1a2f', [
                    item.upper!.name!,
                  ]),
                  textAlign: TextAlign.start,
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(right: 35),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tr('pages.subscription.widgets.item.text_58ab443f', [
                      item.mediaCount ?? '—',
                    ]),
                    textAlign: TextAlign.start,
                    style: style,
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            bottom: 0,
            right: 0,
            height: 35,
            width: 35,
            child: IconButton(
              onPressed: cancelSub,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.outline,
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.delete_outline, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void>? onPushSub(String label, String heroTag, SubItemModel item) {
  if (item.state == 1) {
    SmartDialog.showToast(
      tr('pages.subscription.widgets.item.showtoast_6a54c69d', [label]),
    );
    return null;
  }
  if (item.type == 11) {
    return nav.open(
      RouteId.favDetail,
      parameters: {'mediaId': item.id!.toString(), 'heroTag': heroTag},
    );
  } else {
    return SubDetailPage.toSubDetailPage(
      item.id!,
      heroTag: heroTag,
      subInfo: item,
    );
  }
}
