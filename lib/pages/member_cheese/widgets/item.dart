import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space_cheese/item.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

class MemberCheeseItem extends StatelessWidget {
  const MemberCheeseItem({super.key, required this.item, this.onRemove});

  final SpaceCheeseItem item;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final flight = VideoCardFlight(context, item.cover);
    final theme = Theme.of(context);
    Widget child = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExpandedCardTitle(
          child: Text(
            item.title ?? '—',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (item.status != null) ...[
          const SizedBox(height: 6),
          Text(
            item.status!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (int.tryParse(item.ctime ?? '') case final timestamp?) ...[
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              tr('pages.member_cheese.widgets.item.text_ad0d0b89', [
                DateFormatUtils.dateFormat(timestamp),
              ]),
              style: TextStyle(fontSize: 12, color: theme.colorScheme.outline),
            ),
          ),
        ],
      ],
    );
    if (onRemove != null) {
      child = Stack(
        clipBehavior: Clip.none,
        children: [
          child,
          Positioned(
            right: 0,
            bottom: -8,
            child: iconButton(
              tooltip: tr('pages.member_cheese.widgets.item.tooltip_6135d415'),
              onPressed: onRemove,
              icon: const Icon(Icons.clear),
              iconColor: theme.colorScheme.outline,
            ),
          ),
        ],
      );
    }
    void onLongPress() =>
        imageSaveDialog(context, title: item.title, cover: item.cover);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: flight.tap(
          () => openSeries(course: true, seasonId: item.seasonId),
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
            children: [
              AspectRatio(
                aspectRatio: Style.aspectRatio,
                child: LayoutBuilder(
                  builder: (context, boxConstraints) {
                    Widget child = flight.cover(
                      NetworkImgLayer(
                        src: item.cover,
                        width: boxConstraints.maxWidth,
                        height: boxConstraints.maxHeight,
                      ),
                    );
                    if (item.marks?.isNotEmpty == true) {
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          child,
                          PBadge(right: 6, top: 6, text: item.marks!.join('|')),
                        ],
                      );
                    }
                    return child;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
