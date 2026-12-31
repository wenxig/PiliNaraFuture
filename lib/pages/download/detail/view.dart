import 'package:collection/collection.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart'
    hide SliverGridDelegateWithMaxCrossAxisExtent;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/appbar/appbar.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/downloads/presentation/scope.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_folder.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart'
    show MultiSelectMixin;
import 'package:pilinarafuture/pages/download/detail/widgets/item.dart';
import 'package:pilinarafuture/pages/download/download_action_mixin.dart';
import 'package:pilinarafuture/pages/download/utils/cache_delete_confirm.dart';
import 'package:pilinarafuture/pages/download/utils/cache_export.dart';
import 'package:pilinarafuture/pages/download/utils/card_menu.dart';
import 'package:pilinarafuture/pages/download/widgets/folder_dialog.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

/// 视频页内的条目列表：视频/分P 页 → 条目（分P 或番剧分集）。
class DownloadDetailPage extends StatefulWidget {
  const DownloadDetailPage({
    super.key,
    required this.seasonKey,
    required this.pageId,
    required this.title,
    required this.progress,
  });

  final String seasonKey;
  final String pageId;
  final String title;
  final ChangeNotifier progress;

  @override
  State<DownloadDetailPage> createState() => _DownloadDetailPageState();
}

class _DownloadDetailPageState extends State<DownloadDetailPage>
    with
        MultiSelectMixin<BiliDownloadEntryInfo>,
        GridMixin,
        BaseDownloadActionMixin<DownloadDetailPage, BiliDownloadEntryInfo>,
        CommonDownloadActionMixin<DownloadDetailPage> {
  final _downloadItems = ListSignal<BiliDownloadEntryInfo>([]);
  late final _folders = context.downloads.folders;
  late final _libraryService = context.downloads.library;

  @override
  ListSignal<BiliDownloadEntryInfo> get list => _downloadItems;

  @override
  late final downloadService = context.downloads.queue;

  @override
  MultiSelectMixin<BiliDownloadEntryInfo> get multiSelectCtr => this;

  @override
  void initState() {
    super.initState();
    _loadList();
    _libraryService.changes.addListener(_loadList);
  }

  @override
  void dispose() {
    _libraryService.changes.removeListener(_loadList);
    super.dispose();
  }

  Future<void> _loadList() async {
    await _libraryService.waitForInitialization;
    if (!mounted) {
      return;
    }
    final hadItems = _downloadItems.isNotEmpty;
    final page = _libraryService
        .seasonByKey(widget.seasonKey)
        ?.pages
        .firstWhereOrNull((e) => e.pageId == widget.pageId);
    final entries = page?.entries;
    if (entries == null || entries.isEmpty) {
      _downloadItems.clear();
      // 这一页的缓存被删光时退出，避免停在空列表上。
      if (hadItems && mounted) {
        finishRoute(context);
      }
      return;
    }
    _downloadItems.value = entries.toList()..sort(downloadEntrySort);
  }

  Future<void> _exportSelected() async {
    final entries = allChecked.toList();
    handleSelect();
    await exportDownloadEntries(entries);
  }

  /// 在视频页内部勾选得到的是独立条目，哪怕整页都选上了。
  Future<void> _addSelectedToFolder() async {
    final items = DownloadFolderItem.ofEntries(allChecked);
    if (items.isEmpty) {
      return;
    }
    final folderIds = await showDownloadFolderPickerDialog(context: context);
    if (folderIds == null || folderIds.isEmpty) {
      return;
    }
    final added = await _folders.addItemsToFolders(
      items,
      folderIds,
    );
    handleSelect();
    SmartDialog.showToast(
      added == 0
          ? tr('pages.download.detail.view.showtoast_83b366ae')
          : tr('pages.download.detail.view.showtoast_45495610'),
    );
  }

  @override
  void onRemove() {
    confirmDeleteEntries(
      context: context,
      entries: allChecked,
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
                  child: Text(tr('pages.download.detail.view.text_54276be3')),
                ),
                if (PlatformUtils.isAndroid)
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: checkedCount == 0 ? null : _exportSelected,
                    child: Text(tr('pages.download.detail.view.text_76420433')),
                  ),
              ],
              child: AppBar(
                title: Text(widget.title),
                actions: [
                  IconButton(
                    tooltip: tr('pages.download.detail.view.tooltip_461e085d'),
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
                      if (_downloadItems.isNotEmpty) {
                        return SliverGrid.builder(
                          gridDelegate: gridDelegate,
                          itemBuilder: (context, index) {
                            final entry = _downloadItems[index];
                            return DetailItem(
                              entry: entry,
                              progress: widget.progress,
                              downloadService: downloadService,
                              showTitle: false,
                              controller: this,
                              playContext: DownloadVideoPlayContext.season(
                                widget.seasonKey,
                              ),
                              onDelete: () =>
                                  _libraryService.deleteEntries([entry]),
                              extraMoreItemsBuilder: (menuContext) =>
                                  buildAddEntriesToFolderMenuItems(
                                    context: menuContext,
                                    entries: [entry],
                                  ),
                            );
                          },
                          itemCount: _downloadItems.length,
                        );
                      }
                      return const HttpError();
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
