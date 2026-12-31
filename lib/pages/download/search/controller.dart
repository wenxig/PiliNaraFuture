import 'dart:async' show unawaited;

import 'package:flutter/widgets.dart' show Text;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart'
    show MultiSelectMixin;
import 'package:pilinarafuture/pages/common/search/common_search_controller.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class DownloadSearchController
    extends
        CommonSearchController<
          List<BiliDownloadEntryInfo>,
          BiliDownloadEntryInfo
        >
    with MultiSelectMixin<BiliDownloadEntryInfo> {
  final _downloadService = Get.find<DownloadService>();
  final _libraryService = Get.find<DownloadLibraryService>();

  @override
  List<BiliDownloadEntryInfo> get list =>
      loadingState.value.dataOrNull ?? const [];

  @override
  Future<LoadingState<List<BiliDownloadEntryInfo>>> customGetData() async {
    final text = editController.text.toLowerCase();
    return Success(
      _downloadService.downloadList
          .where(
            (e) =>
                e.title.toLowerCase().contains(text) ||
                e.showTitle.toLowerCase().contains(text) ||
                (e.ownerName?.toLowerCase().contains(text) ?? false),
          )
          .toList(),
    );
  }

  void onRemoveSingle(int index, BiliDownloadEntryInfo entry) {
    loadingState
      ..value.data!.removeAt(index)
      ..notifyMutation();
    unawaited(() async {
      await localBoxes.watchProgress.delete(entry.cid.toString());
      await _libraryService.clearLastLocalPlayedIfCid(entry.cid);
      await _downloadService.deleteDownload(entry: entry, removeList: true);
    }());
  }

  @override
  void onRemove() {
    showConfirmDialog(
      context: Get.context!,
      title: Text(tr('pages.download.search.controller.text_410071c0')),
      onConfirm: () async {
        SmartDialog.showLoading();
        final allChecked = this.allChecked.toSet();
        for (final entry in allChecked) {
          await localBoxes.watchProgress.delete(entry.cid.toString());
          await _libraryService.clearLastLocalPlayedIfCid(entry.cid);
          await _downloadService.deleteDownload(
            entry: entry,
            removeList: true,
            refresh: false,
          );
        }
        loadingState
          ..value.data!.removeWhere(allChecked.contains)
          ..notifyMutation();
        _downloadService.flagNotifier.refresh();
        if (enableMultiSelect.value) {
          handleSelect();
        }
        SmartDialog.dismiss();
      },
    );
  }
}
