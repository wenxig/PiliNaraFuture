import 'dart:async' show unawaited;
import 'dart:io' show Directory;

import 'package:collection/collection.dart';
import 'package:get/get.dart';

import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_info.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';
import 'package:pilinarafuture/services/download/download_folder_service.dart';
import 'package:pilinarafuture/services/download/download_index.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

/// 离线缓存的派生视图与续播状态。
///
/// 分组不落盘：归属由条目自己携带（`season_info` / `seasonId` / `pageData`），
/// 这里只把它摊成 合集 → 视频/分P 页 → 条目 三层，供页面与播放列表使用。
/// 因此条目一删就自动出组，不存在需要同步的第二份数据。
class DownloadLibraryService extends GetxService {
  DownloadLibraryService(this._downloadService, this._folderService);

  final DownloadService _downloadService;
  final DownloadFolderService _folderService;

  /// 起播 5 秒内不记续播；距结束 400ms 内视为已看完。
  static const _minContinueProgressMs = 5000;
  static const _completedThresholdMs = 400;

  final flagNotifier = SetNotifier();

  final seasons = ListSignal<DownloadSeasonInfo>([]);

  final continueTarget = Signal<DownloadContinueTarget?>(null);

  late final Future<void> waitForInitialization;

  @override
  void onInit() {
    super.onInit();
    waitForInitialization = _init();
  }

  @override
  void onClose() {
    _downloadService.flagNotifier.remove(_onDownloadChanged);
    super.onClose();
  }

  Future<void> _init() async {
    await _folderService.waitForInitialization;
    if (isClosed) return;
    await loadSeasons(notify: false);
    if (!isClosed) _downloadService.flagNotifier.add(_onDownloadChanged);
  }

  void _onDownloadChanged() => unawaited(loadSeasons());

  Future<void> loadSeasons({bool notify = true}) async {
    await _downloadService.waitForInitialization;
    if (isClosed) {
      return;
    }
    seasons.value = _downloadService.index.seasons;
    continueTarget.value = resolveLastLocalPlayed();
    if (notify) {
      flagNotifier.refresh();
    }
  }

  Future<void> refreshContinueTarget() async {
    await _downloadService.waitForInitialization;
    if (isClosed) {
      return;
    }
    continueTarget.value = resolveLastLocalPlayed();
  }

  DownloadSeasonInfo? seasonByKey(String seasonKey) =>
      _downloadService.index.seasonByKey(seasonKey);

  /// 本地视频页的播放列表，只保留已缓存完成的条目。
  ///
  /// 文件夹范围按用户在文件夹里排出的顺序；合集范围按 合集 → 视频/分P 页 →
  /// 分P序号；[context] 为空或范围已失效时返回全部缓存。
  List<BiliDownloadEntryInfo> resolvePlaylist(
    DownloadVideoPlayContext? context,
  ) {
    if (context?.isFolder == true) {
      return _folderService
          .resolveFolderEntries(context!.folderId!)
          .where((e) => e.isCompleted)
          .toList();
    }
    final seasonKey = context?.isSeason == true ? context!.seasonKey : null;
    final list = <BiliDownloadEntryInfo>[];
    for (final season in seasons) {
      if (seasonKey != null && season.playlistKey != seasonKey) {
        continue;
      }
      list.addAll(
        DownloadIndex.entriesOfSeason(season).where((e) => e.isCompleted),
      );
    }
    return list;
  }

  bool _isContinueProgress(int progressMs, int durationMs) =>
      durationMs > 0 &&
      progressMs > _minContinueProgressMs &&
      progressMs < durationMs - _completedThresholdMs;

  Future<void> updateLastLocalPlayed({
    required BiliDownloadEntryInfo entry,
    required int progressMs,
    required DownloadVideoPlayContext playContext,
  }) async {
    if (!_isContinueProgress(progressMs, entry.totalTimeMilli)) {
      await clearLastLocalPlayedIfCid(entry.cid);
      return;
    }
    final scope = switch (playContext) {
      final ctx when ctx.isFolder => DownloadPlaylistScope.folder,
      final ctx when ctx.isSeason => DownloadPlaylistScope.season,
      _ => DownloadPlaylistScope.all,
    };
    await localBoxes.localCache.put(
      LocalCacheKey.lastLocalPlayed,
      DownloadContinueRecord(
        cid: entry.cid,
        updatedAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        scope: scope,
        seasonKey: scope == DownloadPlaylistScope.season
            ? playContext.seasonKey
            : null,
        folderId: scope == DownloadPlaylistScope.folder
            ? playContext.folderId
            : null,
      ).toJson(),
    );
  }

  Future<void> clearLastLocalPlayed() =>
      localBoxes.localCache.delete(LocalCacheKey.lastLocalPlayed);

  Future<void> clearLastLocalPlayedIfCid(int cid) async {
    final record = DownloadContinueRecord.fromJson(
      localBoxes.localCache.get(LocalCacheKey.lastLocalPlayed),
    );
    if (record?.cid == cid) {
      await clearLastLocalPlayed();
    }
  }

  /// 解析续播目标：条目、缓存进度都还在，且记录里的合集仍包含它时才返回。
  DownloadContinueTarget? resolveLastLocalPlayed() {
    final raw = localBoxes.localCache.get(LocalCacheKey.lastLocalPlayed);
    final record = DownloadContinueRecord.fromJson(raw);
    if (raw != null && record == null) {
      unawaited(clearLastLocalPlayed());
      return null;
    }
    if (record == null) {
      return null;
    }
    final entry = _downloadService.downloadList.firstWhereOrNull(
      (item) => item.cid == record.cid && item.isCompleted,
    );
    if (entry == null ||
        entry.totalTimeMilli <= 0 ||
        !Directory(entry.entryDirPath).existsSync()) {
      unawaited(clearLastLocalPlayed());
      return null;
    }
    final progressMs = localBoxes.watchProgress.get(record.cid.toString());
    if (progressMs == null ||
        !_isContinueProgress(progressMs, entry.totalTimeMilli)) {
      unawaited(clearLastLocalPlayed());
      return null;
    }
    var playContext = const DownloadVideoPlayContext.all();
    final seasonKey = record.seasonKey;
    final folderId = record.folderId;
    if (record.scope == DownloadPlaylistScope.season && seasonKey != null) {
      final season = seasonByKey(seasonKey);
      if (season != null &&
          DownloadIndex.entriesOfSeason(season)
              .any((e) => e.cid == record.cid)) {
        playContext = DownloadVideoPlayContext.season(seasonKey);
      }
    } else if (record.scope == DownloadPlaylistScope.folder &&
        folderId != null) {
      final folder = _folderService.getFolder(folderId);
      if (folder != null &&
          _folderService
              .resolveFolderEntries(folderId)
              .any((entry) => entry.cid == record.cid)) {
        playContext = DownloadVideoPlayContext.folder(folderId);
      }
    }
    return DownloadContinueTarget(
      entry: entry,
      playContext: playContext,
      progressMs: progressMs,
      durationMs: entry.totalTimeMilli,
    );
  }
}
