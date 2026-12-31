import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart'
    hide SliverGridDelegateWithMaxCrossAxisExtent;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/appbar/appbar.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_folder.dart';
import 'package:pilinarafuture/models_new/download/download_info.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/pages/download/detail/widgets/item.dart';
import 'package:pilinarafuture/pages/download/download/widgets/page.dart';
import 'package:pilinarafuture/pages/download/download_action_mixin.dart';
import 'package:pilinarafuture/pages/download/utils/cache_delete_confirm.dart';
import 'package:pilinarafuture/pages/download/utils/cache_export.dart';
import 'package:pilinarafuture/pages/download/utils/card_menu.dart';
import 'package:pilinarafuture/pages/download/widgets/folder_dialog.dart';
import 'package:pilinarafuture/services/download/download_folder_service.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

/// 合集内的视频列表：合集 → 视频/分P 页 →（点进去才是）条目。
class DownloadPagePage extends StatefulWidget {
  const DownloadPagePage({
    super.key,
    required this.seasonKey,
    required this.progress,
  });

  /// 所属合集的 [DownloadSeasonInfo.playlistKey]。
  final String seasonKey;
  final ChangeNotifier progress;

  @override
  State<DownloadPagePage> createState() => _DownloadPagePageState();
}

class _DownloadPagePageState extends State<DownloadPagePage>
    with
        MultiSelectMixin<DownloadPageInfo>,
        GridMixin,
        BaseDownloadActionMixin<DownloadPagePage, DownloadPageInfo> {
  final _pages = ListSignal<DownloadPageInfo>([]);
  final _libraryService = Get.find<DownloadLibraryService>();

  @override
  ListSignal<DownloadPageInfo> get list => _pages;

  @override
  final downloadService = Get.find<DownloadService>();

  @override
  MultiSelectMixin<DownloadPageInfo> get multiSelectCtr => this;

  @override
  void initState() {
    super.initState();
    _loadList();
    _libraryService.flagNotifier.add(_loadList);
  }

  @override
  void dispose() {
    _libraryService.flagNotifier.remove(_loadList);
    super.dispose();
  }

  static int _sort(DownloadPageInfo a, DownloadPageInfo b) {
    if (a.sortKey == b.sortKey) {
      return b.entries.first.avid.compareTo(a.entries.first.avid);
    }
    return a.sortKey.compareTo(b.sortKey);
  }

  Future<void> _loadList() async {
    await _libraryService.waitForInitialization;
    if (!mounted) {
      return;
    }
    final hadPages = _pages.isNotEmpty;
    final pages = _libraryService.seasonByKey(widget.seasonKey)?.pages;
    if (pages == null || pages.isEmpty) {
      _pages.clear();
      // 合集被整块删掉时退出这一层，避免停在空列表上。
      if (hadPages && mounted) {
        Get.back();
      }
      return;
    }
    _pages.value = pages.toList()..sort(_sort);
  }

  @override
  Future<bool> onUpdate(
    Future<bool> Function(BiliDownloadEntryInfo e) toElement,
  ) async {
    if (checkUpdateCount(checkedCount)) return false;

    bool dismiss = false;
    SmartDialog.showLoading(
      onDismiss: () {
        dismiss = true;
        handleSelect();
      },
    );

    bool isSuccess = true;
    for (final chunk in allChecked.mapChunked(kUpdateConcurrency, (page) async {
      bool isSuccess = true;
      for (final chunk in page.entries.mapChunked(
        kUpdateConcurrency,
        toElement,
      )) {
        final res = await Future.wait(chunk);
        if (res.any((e) => !e)) isSuccess = false;
        if (dismiss) break;
      }
      return isSuccess;
    })) {
      final res = await Future.wait(chunk);
      if (res.any((e) => !e)) isSuccess = false;
      if (dismiss) break;
    }

    toastUpdateResult(dismiss, isSuccess);

    return isSuccess;
  }

  Future<void> _exportSelected() async {
    final entries = [for (final page in allChecked) ...page.entries];
    handleSelect();
    await exportDownloadEntries(entries);
  }

  /// 把勾选的视频页加进文件夹：一个视频页就是一个条目。只勾了其中几集的情况
  /// 不在这里——那是在条目列表里选的，粒度是单条。
  Future<void> _addSelectedToFolder() async {
    final items = allChecked.map((page) => page.toFolderItem()).toList();
    if (items.isEmpty) {
      return;
    }
    final folderIds = await showDownloadFolderPickerDialog(context: context);
    if (folderIds == null || folderIds.isEmpty) {
      return;
    }
    final added = await Get.find<DownloadFolderService>().addItemsToFolders(
      items,
      folderIds,
    );
    handleSelect();
    SmartDialog.showToast(
      added == 0
          ? tr('pages.download.page.view.showtoast_83b366ae')
          : tr('pages.download.page.view.showtoast_45495610'),
    );
  }

  @override
  void onRemove() {
    confirmDeletePages(
      context: Get.context!,
      downloadService: downloadService,
      pages: allChecked,
    ).then((deleted) {
      if (deleted) {
        handleSelect();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (_) {
        final enableMultiSelect = this.enableMultiSelect.value;
        final title = _libraryService
            .seasonByKey(widget.seasonKey)
            ?.seasonInfo
            ?.title;
        return popScope(
          canPop: !enableMultiSelect,
          onPopInvokedWithResult: (didPop, result) {
            if (enableMultiSelect) {
              handleSelect();
            }
          },
          child: SimpleScaffold(
            appBar: MultiSelectAppBarWidget(
              ctr: this,
              visible: enableMultiSelect,
              actions: [
                updateBtn(),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: checkedCount == 0 ? null : _addSelectedToFolder,
                  child: Text(tr('pages.download.page.view.text_54276be3')),
                ),
                if (PlatformUtils.isAndroid)
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: checkedCount == 0 ? null : _exportSelected,
                    child: Text(tr('pages.download.page.view.text_76420433')),
                  ),
              ],
              child: AppBar(
                title: Text(
                  title ?? tr('pages.download.page.view.text_535af439'),
                ),
                actions: [
                  IconButton(
                    tooltip: tr('pages.download.page.view.tooltip_461e085d'),
                    onPressed: () {
                      if (enableMultiSelect) {
                        handleSelect();
                      } else {
                        this.enableMultiSelect.value = true;
                      }
                    },
                    icon: const Icon(Icons.edit_note),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ),
            body: CustomScrollView(
              slivers: [
                ViewSliverSafeArea(
                  sliver: SignalBuilder(
                    builder: (_) {
                      if (_pages.isEmpty) {
                        return const HttpError();
                      }
                      return SliverGrid.builder(
                        gridDelegate: gridDelegate,
                        itemBuilder: (context, index) {
                          final page = _pages[index];
                          if (page.entries.length == 1) {
                            final entry = page.entries.first;
                            return DetailItem(
                              entry: entry,
                              progress: widget.progress,
                              downloadService: downloadService,
                              showTitle: true,
                              controller: this,
                              selectionItem: page,
                              playContext: DownloadVideoPlayContext.season(
                                widget.seasonKey,
                              ),
                              extraMoreItemsBuilder: (menuContext) =>
                                  buildAddEntriesToFolderMenuItems(
                                    context: menuContext,
                                    entries: [entry],
                                  ),
                            );
                          }
                          return PageInfoItem(
                            controller: this,
                            downloadService: downloadService,
                            selectable: page,
                            pageInfo: page,
                            seasonKey: widget.seasonKey,
                            enableMultiSelect: enableMultiSelect,
                            progress: widget.progress,
                            updatePageDm: updatePageDm,
                            updatePageSeg: updatePageSeg,
                            updatePageVolume: updatePageVolume,
                            updatePagePlayInfo: updatePagePlayInfo,
                            updatePageSeasonInfo: updatePageSeasonInfo,
                          );
                        },
                        itemCount: _pages.length,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
