import 'dart:async' show unawaited;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/presentation/multi_select.dart'
    show MultiSelectMixin, RemovableSelection;
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/state/signals.dart';

class DownloadSearchController
    extends SearchResults<List<BiliDownloadEntryInfo>, BiliDownloadEntryInfo>
    with MultiSelectMixin<BiliDownloadEntryInfo>
    implements RemovableSelection<BiliDownloadEntryInfo> {
  DownloadSearchController(this._libraryService, this._confirm);
  final DownloadLibraryService _libraryService;
  final Future<bool> Function() _confirm;

  @override
  List<BiliDownloadEntryInfo> get list =>
      loadingState.value.dataOrNull ?? const [];

  @override
  Future<LoadingState<List<BiliDownloadEntryInfo>>> customGetData() async {
    final text = keyword.toLowerCase();
    return Success(
      _libraryService.queue.downloadList
          .where(
            (e) =>
                e.title.toLowerCase().contains(text) ||
                e.showTitle.toLowerCase().contains(text) ||
                (e.ownerName?.toLowerCase().contains(text) ?? false),
          )
          .toList(),
    );
  }

  Future<void> _remove(List<BiliDownloadEntryInfo> entries) async {
    if (entries.isEmpty) return;
    await _libraryService.deleteEntries(entries, downloadNext: true);
    if (disposed) return;
    final ids = entries.map((entry) => entry.cid).toSet();
    if (loadingState.value.dataOrNull case final results?) {
      results.removeWhere((entry) => ids.contains(entry.cid));
      loadingState.notifyMutation();
    }
    reconcileSelection();
  }

  void onRemoveSingle(BiliDownloadEntryInfo entry) =>
      unawaited(_remove([entry]));

  @override
  Future<void> onRemove() async {
    final selected = allChecked.toList();
    if (selected.isEmpty || !await _confirm()) return;
    SmartDialog.showLoading<void>();
    try {
      await _remove(selected);
    } finally {
      SmartDialog.dismiss<void>();
    }
  }
}
