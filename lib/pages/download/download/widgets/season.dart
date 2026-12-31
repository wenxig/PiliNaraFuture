import 'package:pilinarafuture/pages/download/widgets/entry_actions.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/select_mask.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_folder.dart';
import 'package:pilinarafuture/models_new/download/download_info.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/pages/download/page/view.dart';
import 'package:pilinarafuture/pages/download/utils/cache_delete_confirm.dart';
import 'package:pilinarafuture/pages/download/utils/card_menu.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:material_ui/material_ui.dart';

/// 合集卡片：一个 UGC 合集就是一个合集，PGC 一季走 [PageInfoItem]。
///
/// 多选对象由 [selectable] 给出：在缓存首页就是这张卡片对应的
/// [DownloadSeasonInfo]，在手动文件夹里则是那张卡片的替身条目。
class SeasonInfoItem<T> extends StatelessWidget {
  const SeasonInfoItem({
    super.key,
    required this.controller,
    required this.downloadService,
    required this.season,
    required this.seasonInfo,
    required this.selectable,
    required this.enableMultiSelect,
    required this.progress,
    required this.updateSeasonDm,
    required this.updateSeasonSeg,
    required this.updateSeasonVolume,
    required this.updateSeasonPlayInfo,
    required this.updateSeasonSeasonInfo,
  });

  final MultiSelectMixin<T> controller;
  final DownloadService downloadService;
  final DownloadSeasonInfo season;
  final SeasonInfo seasonInfo;

  /// 多选时被勾选的对象。
  final T selectable;
  final bool enableMultiSelect;
  final ChangeNotifier progress;
  final ValueChanged<DownloadSeasonInfo> updateSeasonDm;
  final ValueChanged<DownloadSeasonInfo> updateSeasonSeg;
  final ValueChanged<DownloadSeasonInfo> updateSeasonVolume;
  final ValueChanged<DownloadSeasonInfo> updateSeasonPlayInfo;
  final ValueChanged<DownloadSeasonInfo> updateSeasonSeasonInfo;

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.of(context);

    void onLongPress() {
      if (enableMultiSelect) {
        return;
      }
      final menuContext = context;
      showDialog(
        context: context,
        builder: (context) => SimpleDialog(
          clipBehavior: Clip.hardEdge,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            DialogOption(
              onPressed: () {
                Get.back();
                confirmDeletePages(
                  context: menuContext,
                  downloadService: downloadService,
                  pages: season.pages,
                  title: tr(
                    'pages.download.download.widgets.season.title_9ee5b504',
                  ),
                );
              },
              child: Text(
                tr('pages.download.download.widgets.season.text_2f9daa82'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
            DialogOption(
              onPressed: () {
                Get.back();
                updateSeasonDm(season);
              },
              child: Text(
                tr('pages.download.download.widgets.season.text_58d9f3e2'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
            DialogOption(
              onPressed: () {
                Get.back();
                updateSeasonSeg(season);
              },
              child: Text(
                tr('pages.download.download.widgets.season.text_600f77b2'),
              ),
            ),
            DialogOption(
              onPressed: () {
                Get.back();
                updateSeasonSeasonInfo(season);
              },
              child: Text(
                tr('pages.download.download.widgets.season.text_b3d6f089'),
              ),
            ),
            DialogOption(
              onPressed: () {
                Get.back();
                updateSeasonVolume(season);
              },
              child: Text(
                tr('pages.download.download.widgets.season.text_5fc269cf'),
              ),
            ),
            DialogOption(
              onPressed: () {
                Get.back();
                updateSeasonPlayInfo(season);
              },
              child: Text(
                tr('pages.download.download.widgets.season.text_2686c51c'),
              ),
            ),
          ],
        ),
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () {
          if (controller.enableMultiSelect.value) {
            controller.onSelect(selectable);
            return;
          }
          Get.to(
            DownloadPagePage(seasonKey: season.playlistKey, progress: progress),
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
            spacing: 10,
            children: [
              Stack(
                clipBehavior: .none,
                children: [
                  AspectRatio(
                    aspectRatio: Style.aspectRatio,
                    child: LayoutBuilder(
                      builder: (context, constraints) => NetworkImgLayer(
                        src: seasonInfo.cover,
                        width: constraints.maxWidth,
                        height: constraints.maxHeight,
                      ),
                    ),
                  ),
                  PBadge(
                    text: tr(
                      'pages.download.download.widgets.season.text_535af439',
                    ),
                    top: 6.0,
                    right: 6.0,
                  ),
                  PBadge(
                    text: tr(
                      'pages.download.download.widgets.season.text_58ab443f',
                      [
                        season.pages.fold<int>(
                          0,
                          (a, b) => a + b.entries.length,
                        ),
                      ],
                    ),
                    right: 6.0,
                    bottom: 6.0,
                    isBold: false,
                    type: .gray,
                  ),
                  Positioned.fill(
                    child: selectedItemMask(
                      colorScheme,
                      controller.selection,
                      selectable,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        seasonInfo.title,
                        textAlign: TextAlign.start,
                        style: const TextStyle(
                          height: 1.42,
                          letterSpacing: 0.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Row(
                      crossAxisAlignment: .end,
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            seasonInfo.uname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.6,
                              color: colorScheme.outline,
                            ),
                          ),
                        ),
                        season.pages.first.entries.first.moreBtn(
                          colorScheme,
                          extraItemsBuilder: (menuContext) =>
                              buildGroupCardMenuItems(
                                context: menuContext,
                                entries: [
                                  for (final page in season.pages)
                                    ...page.entries,
                                ],
                                item: season.toFolderItem(),
                              ),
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
