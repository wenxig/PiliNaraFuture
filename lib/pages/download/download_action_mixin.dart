import 'package:pilinarafuture/common/widgets/flutter/morph_menu.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_info.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

const kUpdateConcurrency = 10;

const kMaxUpdateCount = 1000;
bool checkUpdateCount(int count) {
  switch (count) {
    case 0:
      return true;
    case > kMaxUpdateCount:
      SmartDialog.showToast(
        tr('pages.download.download_action_mixin.showtoast_823a86d7', [
          kMaxUpdateCount,
        ]),
      );
      return true;
  }
  return false;
}

void toastUpdateResult(bool dismiss, bool isSuccess) {
  if (dismiss) {
    SmartDialog.showToast(
      tr('pages.download.download_action_mixin.showtoast_a37778f1'),
    );
  } else if (isSuccess) {
    SmartDialog.showToast(
      tr('pages.download.download_action_mixin.showtoast_7c0d2664'),
    );
  } else {
    SmartDialog.showToast(
      tr('pages.download.download_action_mixin.showtoast_ec99e5c4'),
    );
  }
  SmartDialog.dismiss();
}

mixin CommonDownloadActionMixin<T extends StatefulWidget>
    on BaseDownloadActionMixin<T, BiliDownloadEntryInfo> {
  @override
  Future<bool> onUpdate(
    Future<bool> Function(BiliDownloadEntryInfo e) toElement,
  ) async {
    if (checkUpdateCount(multiSelectCtr.checkedCount)) return false;

    bool dismiss = false;
    SmartDialog.showLoading(
      onDismiss: () {
        dismiss = true;
        multiSelectCtr.handleSelect();
      },
    );

    bool isSuccess = true;
    for (final chunk in multiSelectCtr.allChecked.mapChunked(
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
}

mixin BaseDownloadActionMixin<
  T extends StatefulWidget,
  E extends MultiSelectData
>
    on State<T> {
  late ColorScheme colorScheme;
  DownloadService get downloadService;
  BaseMultiSelectMixin<E> get multiSelectCtr;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  Future<void> updatePageDm(DownloadPageInfo pageInfo) => updatePage(
    pageInfo,
    (e) => downloadService.downloadDanmaku(entry: e, isUpdate: true),
  );

  Future<void> updatePageSeg(DownloadPageInfo pageInfo) =>
      updatePage(pageInfo, downloadService.updateSegments);

  Future<void> updatePageVolume(DownloadPageInfo pageInfo) =>
      updatePage(pageInfo, downloadService.updateVolume);

  Future<void> updatePagePlayInfo(DownloadPageInfo pageInfo) =>
      updatePage(pageInfo, downloadService.updatePlayInfo);

  Future<void> updatePageSeasonInfo(DownloadPageInfo pageInfo) => updatePage(
    pageInfo,
    downloadService.updateSeasonInfo,
  ).then(downloadService.refreshIfUpdated);

  Future<bool> updatePage(
    DownloadPageInfo pageInfo,
    Future<bool> Function(BiliDownloadEntryInfo e) toElement,
  ) async {
    if (checkUpdateCount(pageInfo.entries.length)) return false;

    bool dismiss = false;
    SmartDialog.showLoading(onDismiss: () => dismiss = true);

    bool isSuccess = true;
    for (final chunk in pageInfo.entries.mapChunked(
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

  Future<void> updateSeasonDm(DownloadSeasonInfo season) => updateSeason(
    season,
    (e) => downloadService.downloadDanmaku(entry: e, isUpdate: true),
  );

  Future<void> updateSeasonSeg(DownloadSeasonInfo season) =>
      updateSeason(season, downloadService.updateSegments);

  Future<void> updateSeasonVolume(DownloadSeasonInfo season) =>
      updateSeason(season, downloadService.updateVolume);

  Future<void> updateSeasonPlayInfo(DownloadSeasonInfo season) =>
      updateSeason(season, downloadService.updatePlayInfo);

  Future<void> updateSeasonSeasonInfo(DownloadSeasonInfo season) =>
      updateSeason(
        season,
        downloadService.updateSeasonInfo,
      ).then(downloadService.refreshIfUpdated);

  Future<bool> updateSeason(
    DownloadSeasonInfo season,
    Future<bool> Function(BiliDownloadEntryInfo e) toElement,
  ) async {
    if (checkUpdateCount(
      season.pages.fold(0, (a, b) => a + b.entries.length),
    )) {
      return false;
    }

    bool dismiss = false;
    SmartDialog.showLoading(onDismiss: () => dismiss = true);

    bool isSuccess = true;
    for (final page in season.pages) {
      if (dismiss) break;
      for (final chunk in page.entries.mapChunked(
        kUpdateConcurrency,
        toElement,
      )) {
        final res = await Future.wait(chunk);
        if (res.any((e) => !e)) isSuccess = false;
        if (dismiss) break;
      }
    }

    toastUpdateResult(dismiss, isSuccess);

    return isSuccess;
  }

  Future<bool> onUpdate(
    Future<bool> Function(BiliDownloadEntryInfo e) toElement,
  );

  void _onUpdateDm() {
    onUpdate((e) => downloadService.downloadDanmaku(entry: e, isUpdate: true));
  }

  void _onUpdateSeg() => onUpdate(downloadService.updateSegments);

  void _onUpdateVolume() => onUpdate(downloadService.updateVolume);

  void _onUpdateSeasonInfo() =>
      onUpdate(downloadService.updateSeasonInfo)
          .then(downloadService.refreshIfUpdated);

  void _onUpdatePlayInfo() => onUpdate(downloadService.updatePlayInfo);

  void _showUpdateMenu(BuildContext context) {
    final renderBox = context.findRenderObject() as RenderBox;
    showMorphMenu(
      context: context,
      source: renderBox.localToGlobal(.zero) & renderBox.size,
      position: PageUtils.menuPosition(
        renderBox.localToGlobal(renderBox.size.bottomLeft(.zero)),
      ),
      items: [
        PopupMenuItem(
          onTap: _onUpdateDm,
          child: Text(tr('pages.download.download_action_mixin.text_58d9f3e2')),
        ),
        PopupMenuItem(
          onTap: _onUpdateSeg,
          child: Text(tr('pages.download.download_action_mixin.text_600f77b2')),
        ),
        PopupMenuItem(
          onTap: _onUpdateSeasonInfo,
          child: Text(tr('pages.download.download_action_mixin.text_b3d6f089')),
        ),
        PopupMenuItem(
          onTap: _onUpdateVolume,
          child: Text(tr('pages.download.download_action_mixin.text_5fc269cf')),
        ),
        PopupMenuItem(
          onTap: _onUpdatePlayInfo,
          child: Text(tr('pages.download.download_action_mixin.text_2686c51c')),
        ),
      ],
    );
  }

  Widget updateBtn() {
    return Builder(
      builder: (context) => TextButton(
        style: TextButton.styleFrom(visualDensity: .compact),
        onPressed: () => _showUpdateMenu(context),
        child: Text(
          tr('pages.download.download_action_mixin.text_3055a035'),
          style: TextStyle(color: colorScheme.onSurface),
        ),
      ),
    );
  }
}
