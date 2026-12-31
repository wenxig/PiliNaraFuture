import 'package:collection/collection.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart'
    hide SliverGridDelegateWithMaxCrossAxisExtent;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/appbar/appbar.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_sliver_safe_area.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/downloads/presentation/scope.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_folder.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart'
    show MultiSelectMixin, RemovableSelection;
import 'package:pilinarafuture/pages/download/detail/widgets/item.dart';
import 'package:pilinarafuture/pages/download/download/widgets/page.dart';
import 'package:pilinarafuture/pages/download/download/widgets/season.dart';
import 'package:pilinarafuture/pages/download/download_action_mixin.dart';
import 'package:pilinarafuture/pages/download/utils/cache_delete_confirm.dart';
import 'package:pilinarafuture/pages/download/utils/cache_export.dart';
import 'package:pilinarafuture/pages/download/utils/card_menu.dart';
import 'package:pilinarafuture/pages/download/utils/open_download_entry.dart';
import 'package:pilinarafuture/pages/download/widgets/folder_card.dart';
import 'package:pilinarafuture/pages/download/widgets/folder_dialog.dart';
import 'package:pilinarafuture/presentation/order_page.dart';
import 'package:pilinarafuture/services/download/download_folder_service.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

enum _FolderSortAction { manual, collection, cacheTime }

/// 手动文件夹的详情：按用户排出的顶层顺序列出成员。
///
/// 合集卡与视频页卡是自动分组里那张卡片的替身，成员按当前缓存实时解析，所以
/// 点进合集卡只加载这一个合集，符合「我只想看这个系列」的直觉；要连播整个
/// 文件夹用「播放全部」，它把成员递归摊平成一维列表后交给播放器，播放器仍然
/// 只处理平铺列表。
class DownloadFolderPage extends StatefulWidget {
  const DownloadFolderPage({super.key, required this.folderId});

  final String folderId;

  @override
  State<DownloadFolderPage> createState() => _DownloadFolderPageState();
}

class _DownloadFolderPageState extends State<DownloadFolderPage>
    with
        MultiSelectMixin<DownloadFolderItem>,
        GridMixin,
        BaseDownloadActionMixin<DownloadFolderPage, DownloadFolderItem>
    implements RemovableSelection<DownloadFolderItem> {
  late final _folderService = context.downloads.folders;
  late final _libraryService = context.downloads.library;
  final _resolved = ListSignal<ResolvedFolderItem>([]);

  bool _isOpening = false;

  @override
  List<DownloadFolderItem> get list => [
    for (final resolved in _resolved) resolved.item,
  ];

  @override
  late final downloadService = context.downloads.queue;

  @override
  MultiSelectMixin<DownloadFolderItem> get multiSelectCtr => this;

  @override
  void initState() {
    super.initState();
    _loadList();
    _folderService.changes.addListener(_loadList);
  }

  @override
  void dispose() {
    _folderService.changes.removeListener(_loadList);
    super.dispose();
  }

  Future<void> _loadList() async {
    await _folderService.waitForInitialization;
    if (!mounted) {
      return;
    }
    final hadItems = _resolved.isNotEmpty;
    if (_folderService.getFolder(widget.folderId) == null) {
      _resolved.clear();
      // 文件夹被删掉时退出这一层，避免停在空列表上。
      if (hadItems && mounted) {
        finishRoute(context);
      }
      return;
    }
    _resolved.value = _folderService.resolveItems(widget.folderId);
    reconcileSelection();
  }

  Future<void> _addSelectedToFolder() async {
    final items = allChecked.toList();
    if (items.isEmpty) {
      return;
    }
    final folderIds = await showDownloadFolderPickerDialog(context: context);
    if (folderIds == null || folderIds.isEmpty) {
      return;
    }
    final added = await _folderService.addItemsToFolders(items, folderIds);
    handleSelect();
    SmartDialog.showToast(
      added == 0
          ? tr('pages.download.folder.view.showtoast_83b366ae')
          : tr('pages.download.folder.view.showtoast_45495610'),
    );
  }

  @override
  void onRemove() {
    final items = allChecked.toList();
    if (items.isEmpty) {
      return;
    }
    confirmRemoveFromFolders(
      context: context,
      folderId: widget.folderId,
      items: items,
    ).then((removed) {
      if (removed && mounted) {
        handleSelect();
      }
    });
  }

  Future<void> _exportSelected() async {
    final entries = [
      for (final item in allChecked) ..._folderService.resolveItemEntries(item),
    ];
    handleSelect();
    if (entries.isEmpty) {
      SmartDialog.showToast(
        tr('pages.download.folder.view.showtoast_41a2772b'),
      );
      return;
    }
    await exportDownloadEntries(entries);
  }

  @override
  Future<bool> onUpdate(
    Future<bool> Function(BiliDownloadEntryInfo e) toElement,
  ) async {
    if (checkUpdateCount(checkedCount)) {
      return false;
    }
    final entries = <int, BiliDownloadEntryInfo>{
      for (final item in allChecked)
        for (final entry in _folderService.resolveItemEntries(item))
          entry.cid: entry,
    };
    if (entries.isEmpty) {
      return false;
    }

    bool dismiss = false;
    SmartDialog.showLoading(
      onDismiss: () {
        dismiss = true;
        handleSelect();
      },
    );

    bool isSuccess = true;
    for (final chunk in entries.values.mapChunked(
      kUpdateConcurrency,
      toElement,
    )) {
      final res = await Future.wait(chunk);
      if (res.any((e) => !e)) isSuccess = false;
      if (dismiss) break;
    }

    toastUpdateResult(dismiss, isSuccess);
    return isSuccess;
  }

  /// 播放全部：把文件夹下所有单视频、合集里的子视频、分P 里的子视频现场递归
  /// 摊平成一维列表交给播放器。
  ///
  /// 播放列表本身由 [DownloadLibraryService.resolvePlaylist] 按同一顺序给出，
  /// 播放器不用认识任何嵌套；这里只是从摊平后的第一条起播。
  Future<void> _playAll() async {
    if (_isOpening) {
      return;
    }
    final entries = _folderService
        .resolveFolderEntries(widget.folderId)
        .where((entry) => entry.isCompleted)
        .toList();
    if (entries.isEmpty) {
      SmartDialog.showToast(
        tr('pages.download.folder.view.showtoast_1562af84'),
      );
      return;
    }
    setState(() {
      _isOpening = true;
    });
    try {
      await openDownloadEntry(
        entry: entries.first,
        playContext: DownloadVideoPlayContext.folder(widget.folderId),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpening = false;
        });
      }
    }
  }

  Future<void> _openSortPage() async {
    if (_resolved.isEmpty) {
      return;
    }
    await editOrder<ResolvedFolderItem>(
      context,
      title: tr('pages.download.folder.view.title_82bb152f', [
        _folderService.getFolder(widget.folderId)?.title ?? '',
      ]),
      items: _resolved,
      identity: (e) => e.item.key,
      row: (_, item, _) => SizedBox(
        height: 100,
        child: DownloadFolderCard(
          title:
              item.entry?.showTitle ??
              item.page?.title ??
              item.season?.seasonInfo?.title ??
              '',
          count: item.entries.length,
          entry: item.entries.firstOrNull,
          subtitle: switch (item.item.kind) {
            DownloadFolderItemKind.season => tr('downloads.collection'),
            DownloadFolderItemKind.page => tr('downloads.page'),
            DownloadFolderItemKind.entry => tr('downloads.single'),
          },
        ),
      ),
      save: (draft) async {
        if (!mounted) return const Failure(null, kind: FailureKind.cancelled);
        await _folderService.reorderItems(widget.folderId, [
          for (final row in draft.snapshot()) row.item,
        ]);
        return const Success(null);
      },
    );
  }

  Future<void> _applyCollectionOrder() async {
    await _folderService.applyCollectionOrder(widget.folderId);
    SmartDialog.showToast(tr('pages.download.folder.view.showtoast_6aa5d4d9'));
  }

  Future<void> _resetOrder() async {
    await _folderService.resetFolderOrder(widget.folderId);
    SmartDialog.showToast(tr('pages.download.folder.view.showtoast_5f44b038'));
  }

  void _onSortSelected(_FolderSortAction action) {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        return;
      }
      switch (action) {
        case _FolderSortAction.manual:
          await _openSortPage();
        case _FolderSortAction.collection:
          await _applyCollectionOrder();
        case _FolderSortAction.cacheTime:
          await _resetOrder();
      }
    });
  }

  Future<void> _renameFolder() async {
    final currentTitle = _folderService.getFolder(widget.folderId)?.title ?? '';
    final name = await showDownloadFolderNameDialog(
      context: context,
      title: tr('pages.download.folder.view.title_da2f8f75'),
      initialValue: currentTitle,
    );
    if (name == null || name == currentTitle) {
      return;
    }
    await _folderService.renameFolder(widget.folderId, name);
  }

  Future<void> _deleteFolder() async {
    final folder = _folderService.getFolder(widget.folderId);
    if (folder == null) {
      return;
    }
    final deleted = await confirmDeleteFolders(
      context: context,
      folders: [folder],
    );
    if (deleted && mounted) {
      finishRoute(context);
    }
  }

  Widget _buildSortBtn() {
    return Builder(
      builder: (context) => IconButton(
        tooltip: tr('pages.download.folder.view.tooltip_a96c9a85'),
        icon: const Icon(Icons.sort),
        onPressed: () {
          showStaticPositionMenu<_FolderSortAction>(
            context: context,
            items: [
              CustomPopupMenuItem(
                value: _FolderSortAction.manual,
                child: Text(tr('pages.download.folder.view.text_2d828150')),
              ),
              CustomPopupMenuItem(
                value: _FolderSortAction.collection,
                child: Text(tr('pages.download.folder.view.text_dd2819da')),
              ),
              CustomPopupMenuItem(
                value: _FolderSortAction.cacheTime,
                child: Text(tr('pages.download.folder.view.text_b5dd37e1')),
              ),
            ],
          ).then((value) {
            if (value != null) {
              _onSortSelected(value);
            }
          });
        },
      ),
    );
  }

  Widget _buildFolderMenu() {
    return Builder(
      builder: (context) => IconButton(
        tooltip: tr('pages.download.folder.view.tooltip_7c7802d8'),
        icon: const Icon(Icons.more_vert),
        onPressed: () {
          showStaticPositionMenu<int>(
            context: context,
            items: [
              CustomPopupMenuItem(
                value: 0,
                child: Text(tr('pages.download.folder.view.text_0d0cbac2')),
              ),
              CustomPopupMenuItem(
                value: 1,
                child: Text(
                  tr('pages.download.folder.view.text_780dfc4c'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
          ).then((value) {
            if (value == 0) {
              _renameFolder();
            } else if (value == 1) {
              _deleteFolder();
            }
          });
        },
      ),
    );
  }

  Widget _buildPlayFab() {
    final padding = MediaQuery.viewPaddingOf(context);
    return Padding(
      padding: EdgeInsets.only(
        right: padding.right + 16,
        bottom: padding.bottom + 16,
      ),
      child: FloatingActionButton.extended(
        onPressed: _playAll,
        icon: const Icon(Icons.play_arrow),
        label: Text(tr('pages.download.folder.view.text_6e6523fc')),
      ),
    );
  }

  /// 与缓存首页同一套渲染规则：多视频合集单独成卡，多P / 整季的视频页成一张
  /// 卡，只有一个条目时平铺成单视频。所以同一个合集在文件夹里和首页长得一样。
  Widget _buildItem(ResolvedFolderItem resolved, bool multiSelect) {
    final item = resolved.item;
    final season = resolved.season;
    final seasonInfo = season?.seasonInfo;

    if (season != null && seasonInfo != null && season.pages.length > 1) {
      return SeasonInfoItem(
        controller: this,
        season: season,
        seasonInfo: seasonInfo,
        selectable: item,
        enableMultiSelect: multiSelect,
        updateSeasonDm: updateSeasonDm,
        updateSeasonSeg: updateSeasonSeg,
        updateSeasonVolume: updateSeasonVolume,
        updateSeasonPlayInfo: updateSeasonPlayInfo,
        updateSeasonSeasonInfo: updateSeasonSeasonInfo,
      );
    }

    final page = resolved.page ?? season?.pages.firstOrNull;
    if (page != null && page.entries.length > 1) {
      return PageInfoItem(
        controller: this,
        selectable: item,
        pageInfo: page,
        seasonKey: season?.playlistKey ?? '',
        enableMultiSelect: multiSelect,
        updatePageDm: updatePageDm,
        updatePageSeg: updatePageSeg,
        updatePageVolume: updatePageVolume,
        updatePagePlayInfo: updatePagePlayInfo,
        updatePageSeasonInfo: updatePageSeasonInfo,
      );
    }

    final entry = resolved.entry ?? resolved.entries.first;
    return DetailItem(
      entry: entry,
      downloadService: downloadService,
      showTitle: true,
      controller: this,
      selectionItem: item,
      playContext: DownloadVideoPlayContext.folder(widget.folderId),
      onDelete: () => _libraryService.deleteEntries([entry]),
      customOnLongPress: () {
        enableMultiSelect.value = true;
        onSelect(item);
      },
      extraMoreItemsBuilder: (menuContext) => [
        CustomPopupMenuItem<void>(
          height: 38,
          child: Text(
            tr('pages.download.folder.view.text_c5ea8d93'),
            style: const TextStyle(fontSize: 13),
          ),
          onTap: () => confirmRemoveFromFolders(
            context: menuContext,
            folderId: widget.folderId,
            items: [item],
          ),
        ),
        ...buildAddToFolderMenuItems(context: menuContext, items: [item]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SignalBuilder(
      builder: (_) {
        final enableMultiSelect = this.enableMultiSelect.value;
        final folder = _folderService.getFolder(widget.folderId);
        final playable = _folderService
            .resolveFolderEntries(widget.folderId)
            .any((entry) => entry.isCompleted);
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
                  child: Text(tr('pages.download.folder.view.text_54276be3')),
                ),
                if (PlatformUtils.isAndroid)
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: checkedCount == 0 ? null : _exportSelected,
                    child: Text(tr('pages.download.folder.view.text_76420433')),
                  ),
              ],
              child: AppBar(
                title: Text(
                  folder?.title ??
                      tr('pages.download.folder.view.text_7c7802d8'),
                ),
                actions: [
                  _buildSortBtn(),
                  _buildFolderMenu(),
                  IconButton(
                    tooltip: tr('pages.download.folder.view.tooltip_461e085d'),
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
            fab: playable && !enableMultiSelect ? _buildPlayFab() : null,
            body: CustomScrollView(
              slivers: [
                ViewSliverSafeArea(
                  sliver: SignalBuilder(
                    builder: (_) {
                      if (_resolved.isEmpty) {
                        return SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: Text(
                                tr('pages.download.folder.view.text_0f7641bd'),
                              ),
                            ),
                          ),
                        );
                      }
                      return SliverGrid.builder(
                        gridDelegate: gridDelegate,
                        itemCount: _resolved.length,
                        itemBuilder: (context, index) =>
                            _buildItem(_resolved[index], enableMultiSelect),
                      );
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: MediaQuery.viewPaddingOf(context).bottom + 100,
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
