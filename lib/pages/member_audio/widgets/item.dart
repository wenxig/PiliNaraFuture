import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/stat/stat.dart';
import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';
import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/audio/presentation/navigation.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pbenum.dart'
    show PlaylistSource;
import 'package:pilinarafuture/models_new/space/space_audio/item.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

class MemberAudioItem extends StatelessWidget {
  const MemberAudioItem(this.item, {super.key});

  final SpaceAudioItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasStat = item.statistic != null;
    void onLongPress() =>
        imageSaveDialog(context, title: item.title, cover: item.cover);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => openAudio(
          itemType: 3,
          id: item.uid!,
          oid: item.id!,
          from: PlaylistSource.MEM_SPACE,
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
                aspectRatio: 1,
                child: LayoutBuilder(
                  builder:
                      (BuildContext context, BoxConstraints boxConstraints) {
                        return NetworkImgLayer(
                          src: item.cover,
                          width: boxConstraints.maxWidth,
                          height: boxConstraints.maxHeight,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(4),
                          ),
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
                      child: Text(
                        item.title ?? '—',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if (item.ctime != null &&
                        (!hasStat ||
                            MediaQuery.textScalerOf(context).scale(14) <= 22))
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          DateFormatUtils.dateFormat(
                            hasStat ? item.ctime! ~/ 1000 : item.ctime!,
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    if (hasStat)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 16,
                          children: [
                            StatWidget(
                              type: StatType.listen,
                              value: item.statistic!.play,
                            ),
                            StatWidget(
                              type: StatType.reply,
                              value: item.statistic!.comment,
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
