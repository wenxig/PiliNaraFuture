import 'package:pilinarafuture/common/widgets/video_card/card_title.dart';
import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:io';

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/select_mask.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/domain/media_files.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;

class DownloadFolderCard extends StatelessWidget {
  const DownloadFolderCard({
    super.key,
    required this.title,
    required this.count,
    this.entry,
    this.onTap,
    this.onLongPress,
    this.trailing,
    this.checked = false,
    this.subtitle,
  });

  final String title;
  final int count;
  final BiliDownloadEntryInfo? entry;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? trailing;
  final bool checked;

  /// 第三行的说明文字，默认按空 / 非空文件夹给。
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: trailing == null
                    ? null
                    : MediaQuery.sizeOf(context).width < 360
                    ? 64
                    : 100,
                child: AspectRatio(
                  aspectRatio: Style.aspectRatio,
                  child: LayoutBuilder(
                    builder: (context, boxConstraints) => ClipRRect(
                      borderRadius: Style.mdRadius,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildCover(
                            context,
                            boxConstraints.maxWidth,
                            boxConstraints.maxHeight,
                          ),
                          selectMask(ColorScheme.of(context), checked),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExpandedCardTitle(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(letterSpacing: 0.3),
                      ),
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        tr('pages.download.widgets.folder_card.text_74d8797f', [
                          count,
                        ]),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                    ),
                    if (MediaQuery.textScalerOf(context).scale(12) <= 17)
                      Text(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        subtitle ??
                            (count == 0
                                ? tr(
                                    'pages.download.widgets.folder_card.text_8413b6ce',
                                  )
                                : tr(
                                    'pages.download.widgets.folder_card.text_23fe137b',
                                  )),
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCover(BuildContext context, double width, double height) {
    if (entry case final entry?) {
      final coverFile = File(
        path.join(entry.entryDirPath, MediaFiles.coverName),
      );
      if (coverFile.existsSync()) {
        return Image.file(
          coverFile,
          width: width,
          height: height,
          fit: BoxFit.cover,
        );
      }
      return NetworkImgLayer(src: entry.cover, width: width, height: height);
    }
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.secondaryContainer,
            theme.colorScheme.surfaceContainerHighest,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(
        Icons.folder_outlined,
        size: 34,
        color: theme.colorScheme.onSecondaryContainer,
      ),
    );
  }
}
