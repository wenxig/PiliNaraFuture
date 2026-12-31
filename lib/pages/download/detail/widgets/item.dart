import 'dart:async';
import 'dart:io';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/video_progress_indicator.dart';
import 'package:pilinarafuture/common/widgets/select_mask.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/features/downloads/presentation/scope.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/pages/download/utils/cache_delete_confirm.dart';
import 'package:pilinarafuture/pages/download/utils/cache_export.dart';
import 'package:pilinarafuture/pages/download/utils/open_download_entry.dart';
import 'package:pilinarafuture/pages/download/widgets/entry_actions.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

class DetailItem extends StatelessWidget {
  const DetailItem({
    super.key,
    required this.entry,
    this.progress,
    required this.downloadService,
    this.onDelete,
    required this.showTitle,
    this.isCurr = false,
    this.playContext,
    this.onPlayReturned,
    this.customOnLongPress,
    this.extraMoreItemsBuilder,
    this.enableTap = true,
    this.showMoreButton = true,
    //
    required this.controller,
    this.selectionItem,
  });

  final BiliDownloadEntryInfo entry;
  final ChangeNotifier? progress;
  final DownloadService downloadService;
  final VoidCallback? onDelete;
  final bool showTitle;
  final bool isCurr;
  final DownloadVideoPlayContext? playContext;
  final Future<void> Function()? onPlayReturned;
  final VoidCallback? customOnLongPress;
  final List<PopupMenuEntry<void>> Function(BuildContext context)?
  extraMoreItemsBuilder;
  final bool enableTap;
  final bool showMoreButton;
  //
  final MultiSelectBase controller;
  final Object? selectionItem;

  void showSegmentsDetail(BuildContext context) => showDialog(
    context: context,
    builder: (context) => SimpleDialog(
      clipBehavior: .hardEdge,
      contentPadding: const .symmetric(vertical: 10),
      children: entry.segments!
          .map(
            (item) => ListTile(
              dense: true,
              title: Text(SegmentType.displayTitleOf(item.category)),
              contentPadding: const .only(left: 16, right: 8),
              subtitle: Text(
                tr('pages.download.detail.widgets.item.text_d884d6af', [
                  DurationUtils.formatDuration(item.segment.first / 1000),
                  DurationUtils.formatDuration(item.segment[1] / 1000),
                ]),
                style: const TextStyle(fontSize: 13),
              ),
            ),
          )
          .toList(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final flight = VideoCardFlight(context, entry.entryDirPath);
    final theme = Theme.of(context);
    final outline = theme.colorScheme.outline;
    final cid = entry.source?.cid ?? entry.pageData?.cid;
    final canActInPlace = entry.isCompleted || onDelete != null;
    final enableMultiSelect = controller.enableMultiSelect.value;
    void onLongPress() {
      if (enableMultiSelect) {
        return;
      }
      customOnLongPress?.call();
    }

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: flight.tap(
          enableTap
              ? () async {
                  if (!canActInPlace) {
                    nav.open(RouteId.downloading);
                    return;
                  }
                  if (enableMultiSelect) {
                    controller.onSelect(selectionItem ?? entry);
                    return;
                  }
                  if (entry.isCompleted) {
                    await openDownloadEntry(
                      entry: entry,
                      playContext: playContext,
                    );
                    if (context.mounted) {
                      Timer(const Duration(milliseconds: 400), () {
                        if (context.mounted) {
                          // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
                          progress?.notifyListeners();
                          onPlayReturned?.call();
                        }
                      });
                    }
                  } else {
                    final curDownload = downloadService.curDownload.value;
                    if (curDownload != null &&
                        curDownload.cid == cid &&
                        curDownload.status.isDownloading) {
                      downloadService.cancelDownload(
                        isDelete: false,
                        downloadNext: false,
                      );
                    } else {
                      downloadService.queueDownload(entry);
                    }
                  }
                }
              : null,
        ),
        onLongPress: enableTap && customOnLongPress != null
            ? onLongPress
            : null,
        onSecondaryTap:
            !enableTap || PlatformUtils.isMobile || customOnLongPress == null
            ? null
            : onLongPress,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Style.safeSpace,
            vertical: 5,
          ),
          child: Row(
            spacing: 10,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AspectRatio(
                    aspectRatio: Style.aspectRatio,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final cover = File(
                          path.join(entry.entryDirPath, MediaFiles.coverName),
                        );
                        final maxWidth = constraints.maxWidth;
                        final maxHeight = constraints.maxHeight;
                        int? cacheWidth, cacheHeight;
                        if (entry.pageData?.cacheWidth ?? false) {
                          cacheWidth = maxWidth.cacheSize(context);
                        } else {
                          cacheHeight = maxHeight.cacheSize(context);
                        }
                        return flight.cover(
                          cover.existsSync()
                              ? ClipRRect(
                                  borderRadius: Style.mdRadius,
                                  child: Image.file(
                                    cover,
                                    width: maxWidth,
                                    height: maxHeight,
                                    fit: BoxFit.cover,
                                    cacheWidth: cacheWidth,
                                    cacheHeight: cacheHeight,
                                    colorBlendMode: NetworkImgLayer.reduce
                                        ? BlendMode.modulate
                                        : null,
                                    color: NetworkImgLayer.reduce
                                        ? NetworkImgLayer.reduceLuxColor
                                        : null,
                                  ),
                                )
                              : NetworkImgLayer(
                                  src: entry.cover,
                                  width: maxWidth,
                                  height: maxHeight,
                                  cacheWidth: entry.pageData?.cacheWidth,
                                ),
                        );
                      },
                    ),
                  ),
                  entry.qaBadge,
                  if (progress != null)
                    ListenableBuilder(
                      listenable: progress!,
                      builder: (_, _) {
                        final progress = localBoxes.watchProgress.get(
                          cid.toString(),
                        );
                        if (progress != null) {
                          return Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Column(
                              crossAxisAlignment: .end,
                              children: [
                                Padding(
                                  padding: const .only(right: 6, bottom: 3),
                                  child: PBadge(
                                    isStack: false,
                                    text: progress >= entry.totalTimeMilli - 400
                                        ? tr(
                                            'pages.download.detail.widgets.item.text_4715b1c2',
                                          )
                                        : '${DurationUtils.formatDuration(progress ~/ 1000)}/'
                                              '${DurationUtils.formatDuration(entry.totalTimeMilli ~/ 1000)}',
                                    type: .gray,
                                  ),
                                ),
                                VideoProgressIndicator(
                                  color: theme.colorScheme.primary,
                                  backgroundColor:
                                      theme.colorScheme.secondaryContainer,
                                  progress: progress / entry.totalTimeMilli,
                                ),
                              ],
                            ),
                          );
                        }
                        return PBadge(
                          text: DurationUtils.formatDuration(
                            entry.totalTimeMilli ~/ 1000,
                          ),
                          right: 6.0,
                          bottom: 7.0,
                          type: PBadgeType.gray,
                        );
                      },
                    )
                  else if (entry.totalTimeMilli != 0)
                    PBadge(
                      text: DurationUtils.formatDuration(
                        entry.totalTimeMilli ~/ 1000,
                      ),
                      right: 6,
                      bottom: 7,
                      type: PBadgeType.gray,
                    ),
                  Positioned.fill(
                    child: selectedItemMask(
                      theme.colorScheme,
                      controller.selection,
                      selectionItem ?? entry,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Column(
                      spacing: 5,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          showTitle ? entry.title : entry.showTitle,
                          textAlign: TextAlign.start,
                          style: TextStyle(
                            fontSize: theme.textTheme.bodyMedium!.fontSize,
                            height: 1.42,
                            letterSpacing: 0.3,
                          ),
                          maxLines: showTitle
                              ? entry.ep != null
                                    ? 1
                                    : 2
                              : 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (showTitle) ...[
                          if (entry.pageData?.part case final part?)
                            if (part != entry.title)
                              Text(
                                part,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                          if (entry.ep?.showTitle case final showTitle?)
                            Text(
                              showTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ],
                    ),
                    if (entry.isCompleted) ...[
                      Positioned(
                        left: 0,
                        right: showMoreButton ? 29 : 0,
                        bottom: 0,
                        child: Text(
                          '${entry.totalBytes.formatSize}${entry.ownerName != null ? '  ${entry.ownerName}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: outline,
                          ),
                        ),
                      ),
                      if (showMoreButton)
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: _buildMoreBtn(context, theme),
                        ),
                    ] else
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: isCurr
                            ? RepaintBoundary(
                                child: SignalBuilder(
                                  builder: (_) {
                                    final curDownload =
                                        downloadService.curDownload.value;
                                    if (curDownload != null) {
                                      final status = curDownload.status;
                                      final color =
                                          status != DownloadStatus.pause
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.outline;
                                      return progressWidget(
                                        statusMsg: status.message,
                                        progressStr:
                                            status ==
                                                    DownloadStatus
                                                        .downloading ||
                                                status == DownloadStatus.pause
                                            ? '${curDownload.downloadedBytes.formatSize}/${curDownload.totalBytes.formatSize}'
                                            : '',
                                        progress: curDownload.totalBytes == 0
                                            ? 0
                                            : curDownload.downloadedBytes /
                                                  curDownload.totalBytes,
                                        color: color,
                                        highlightColor: theme.highlightColor,
                                      );
                                    }
                                    return entryProgress(theme);
                                  },
                                ),
                              )
                            : entryProgress(theme),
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

  Widget entryProgress(ThemeData theme) => progressWidget(
    statusMsg: entry.status.message,
    progressStr: entry.totalBytes == 0
        ? ''
        : '${entry.downloadedBytes.formatSize}/${entry.totalBytes.formatSize}',
    progress: entry.totalBytes == 0
        ? 0
        : entry.downloadedBytes / entry.totalBytes,
    color: theme.colorScheme.outline,
    highlightColor: theme.highlightColor,
  );

  Widget progressWidget({
    required String statusMsg,
    required String progressStr,
    required double progress,
    required Color color,
    required Color highlightColor,
  }) {
    return Column(
      spacing: 6,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              statusMsg,
              style: TextStyle(fontSize: 12, height: 1, color: color),
            ),
            Text(
              progressStr,
              style: TextStyle(fontSize: 12, height: 1, color: color),
            ),
          ],
        ),
        LinearProgressIndicator(
          // ignore: deprecated_member_use
          year2023: true,
          minHeight: 2.5,
          borderRadius: Style.mdRadius,
          color: color,
          backgroundColor: highlightColor,
          value: progress,
        ),
      ],
    );
  }

  Widget _buildMoreBtn(BuildContext context, ThemeData theme) {
    final canDel = entry.isCompleted;
    return SizedBox(
      width: 29,
      height: 29,
      child: Builder(
        builder: (menuContext) => IconButton(
          constraints: const BoxConstraints.tightFor(width: 29, height: 29),
          padding: EdgeInsets.zero,
          icon: Icon(
            Icons.more_vert_outlined,
            color: theme.colorScheme.outline,
            size: 18,
          ),
          onPressed: () {
            showStaticPositionMenu<void>(
              context: menuContext,
              items: [
                CustomPopupMenuItem<void>(
                  height: 38,
                  child: Text(
                    tr('pages.download.detail.widgets.item.text_c25d74d1'),
                    style: const TextStyle(fontSize: 13),
                  ),
                  onTap: () {
                    if (entry.ep case final ep?) {
                      if (ep.from == VideoType.pugv.name) {
                        PageUtils.viewPugv(
                          seasonId: entry.seasonId,
                          epId: ep.episodeId,
                        );
                      } else {
                        PageUtils.viewPgc(
                          seasonId: entry.seasonId,
                          epId: ep.episodeId,
                        );
                      }
                      return;
                    }
                    PageUtils.toVideoPage(
                      aid: entry.avid,
                      bvid: entry.bvid,
                      cid: entry.cid,
                      epId: entry.ep?.episodeId,
                      title: entry.title,
                      cover: entry.cover,
                    );
                  },
                ),
                if (PlatformUtils.isDesktop)
                  CustomPopupMenuItem<void>(
                    height: 38,
                    child: Text(
                      tr('pages.download.detail.widgets.item.text_51541381'),
                      style: const TextStyle(fontSize: 13),
                    ),
                    onTap: () async {
                      try {
                        final String executable;
                        if (PlatformUtils.isWindows) {
                          executable = 'explorer';
                        } else if (PlatformUtils.isMacOS) {
                          executable = 'open';
                        } else if (PlatformUtils.isLinux) {
                          executable = 'xdg-open';
                        } else {
                          throw UnimplementedError();
                        }
                        await Process.run(executable, [entry.entryDirPath]);
                      } catch (e) {
                        SmartDialog.showToast(e.toString());
                      }
                    },
                  ),
                if (entry.ownerId case final mid?)
                  CustomPopupMenuItem<void>(
                    height: 38,
                    child: Text(
                      tr('pages.download.detail.widgets.item.text_18be04d6', [
                        entry.ownerName != null
                            ? '：${entry.ownerName}'
                            : tr(
                                'pages.download.detail.widgets.item.argument_ce980cbc',
                              ),
                      ]),
                      style: const TextStyle(fontSize: 13),
                    ),
                    onTap: () => nav.space(mid),
                  ),
                if (canDel && PlatformUtils.isAndroid)
                  CustomPopupMenuItem<void>(
                    height: 38,
                    child: Text(
                      tr('pages.download.detail.widgets.item.text_76420433'),
                      style: const TextStyle(fontSize: 13),
                    ),
                    onTap: () => exportDownloadEntry(entry),
                  ),
                ...?extraMoreItemsBuilder?.call(menuContext),
                if (canDel) const PopupMenuDivider(height: 8),
                if (canDel)
                  CustomPopupMenuItem<void>(
                    height: 38,
                    child: Text(
                      tr('pages.download.detail.widgets.item.text_2f9daa82'),
                      style: const TextStyle(fontSize: 13),
                    ),
                    onTap: () async {
                      final library = menuContext.downloads.library;
                      if (!await showDeleteConfirm(
                        context: menuContext,
                        entries: [entry],
                      )) {
                        return;
                      }
                      if (onDelete case final onDelete?) {
                        onDelete();
                      } else {
                        await library.deleteEntries([entry]);
                      }
                    },
                  ),
                if (canDel)
                  CustomPopupMenuItem<void>(
                    height: 38,
                    child: Text(
                      tr('pages.download.detail.widgets.item.text_58d9f3e2'),
                      style: const TextStyle(fontSize: 13),
                    ),
                    onTap: () async {
                      final res = await downloadService.downloadDanmaku(
                        entry: entry,
                        isUpdate: true,
                      );
                      SmartDialog.showToast(
                        res
                            ? tr(
                                'pages.download.detail.widgets.item.showtoast_7c0d2664',
                              )
                            : tr(
                                'pages.download.detail.widgets.item.showtoast_ec99e5c4',
                              ),
                      );
                    },
                  ),
                if (canDel && entry.segments != null)
                  CustomPopupMenuItem<void>(
                    height: 38,
                    child: Text(
                      tr('pages.download.detail.widgets.item.text_39d34306'),
                      style: const TextStyle(fontSize: 13),
                    ),
                    onTap: () => showSegmentsDetail(menuContext),
                  ),
                if (canDel && entry.isCompleted) ...[
                  if (entry.ep != null)
                    CustomPopupMenuItem<void>(
                      height: 38,
                      child: Text(
                        tr('pages.download.detail.widgets.item.text_0ea01318'),
                        style: const TextStyle(fontSize: 13),
                      ),
                      onTap: () async {
                        final res = await downloadService
                            .updatePgcSegmentsAndVolume(entry);
                        SmartDialog.showToast(
                          res
                              ? tr(
                                  'pages.download.detail.widgets.item.showtoast_7c0d2664',
                                )
                              : tr(
                                  'pages.download.detail.widgets.item.showtoast_ec99e5c4',
                                ),
                        );
                      },
                    )
                  else ...[
                    CustomPopupMenuItem<void>(
                      height: 38,
                      child: Text(
                        tr('pages.download.detail.widgets.item.text_b3d6f089'),
                        style: const TextStyle(fontSize: 13),
                      ),
                      onTap: () async {
                        final res = await downloadService.updateUgcSeasonInfo(
                          entry,
                          refresh: true,
                        );
                        SmartDialog.showToast(
                          res
                              ? tr(
                                  'pages.download.detail.widgets.item.showtoast_7c0d2664',
                                )
                              : tr(
                                  'pages.download.detail.widgets.item.showtoast_ec99e5c4',
                                ),
                        );
                      },
                    ),
                    CustomPopupMenuItem<void>(
                      height: 38,
                      child: Text(
                        tr('pages.download.detail.widgets.item.text_1b37940a'),
                        style: const TextStyle(fontSize: 13),
                      ),
                      onTap: () async {
                        final res = await downloadService.updateUgcSegments(
                          entry,
                        );
                        SmartDialog.showToast(
                          res
                              ? tr(
                                  'pages.download.detail.widgets.item.showtoast_7c0d2664',
                                )
                              : tr(
                                  'pages.download.detail.widgets.item.showtoast_ec99e5c4',
                                ),
                        );
                      },
                    ),
                    CustomPopupMenuItem<void>(
                      height: 38,
                      child: Text(
                        tr('pages.download.detail.widgets.item.text_5fc269cf'),
                        style: const TextStyle(fontSize: 13),
                      ),
                      onTap: () async {
                        final res = await downloadService.updateUgcVolume(
                          entry,
                        );
                        SmartDialog.showToast(
                          res
                              ? tr(
                                  'pages.download.detail.widgets.item.showtoast_7c0d2664',
                                )
                              : tr(
                                  'pages.download.detail.widgets.item.showtoast_ec99e5c4',
                                ),
                        );
                      },
                    ),
                  ],
                  CustomPopupMenuItem<void>(
                    height: 38,
                    child: Text(
                      tr('pages.download.detail.widgets.item.text_2686c51c'),
                      style: const TextStyle(fontSize: 13),
                    ),
                    onTap: () async {
                      final res = await downloadService.updatePlayInfo(entry);
                      SmartDialog.showToast(
                        res
                            ? tr(
                                'pages.download.detail.widgets.item.showtoast_7c0d2664',
                              )
                            : tr(
                                'pages.download.detail.widgets.item.showtoast_ec99e5c4',
                              ),
                      );
                    },
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
