import 'dart:async';
import 'dart:io' show Directory, File;

import 'package:flutter/foundation.dart' show ChangeNotifier, ValueChanged;
import 'package:path/path.dart' as path;
import 'package:synchronized/synchronized.dart';

import 'package:pilinarafuture/features/downloads/application/backend.dart';
import 'package:pilinarafuture/features/downloads/application/lane.dart';
import 'package:pilinarafuture/features/downloads/application/updates.dart';
import 'package:pilinarafuture/features/downloads/application/worker.dart';
import 'package:pilinarafuture/features/downloads/data/backend.dart';
import 'package:pilinarafuture/features/downloads/data/download_directory.dart';
import 'package:pilinarafuture/features/downloads/data/entry_store.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart'
    as pgc;
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart'
    as ugc;
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/services/download/download_index.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

// ref https://github.com/10miaomiao/bilimiao2/blob/master/bilimiao-download/src/main/java/cn/a10miaomiao/bilimiao/download/DownloadService.kt

class DownloadService {
  DownloadService({
    required this._directory,
    required this._saveDirectory,
    required bool cachePlayInfo,
    this._scan = DownloadDirectory.scan,
    this._onReadFailure,
    DownloadBackend? backend,
  }) : _worker = DownloadWorker(backend ?? OfflineFiles()),
       _cachePlayInfo = signal(cachePlayInfo) {
    waitForInitialization = _downloadLock.synchronized(_initialize);
  }

  String _directory;
  String get directory => _directory;
  final Future<void> Function(String) _saveDirectory;
  final Future<DownloadSnapshot> Function(String) _scan;
  final void Function(Type)? _onReadFailure;
  int _revision = 0;
  final _downloadLock = Lock();
  final _lane = DownloadLane();
  final _store = DownloadEntryStore();
  final DownloadWorker _worker;
  late final _updates = DownloadUpdates(_worker.backend, _store.save);
  final _deleting = Set<BiliDownloadEntryInfo>.identity();
  bool _changing = false;

  final changes = DownloadChanges();
  final waitDownloadQueue = ListSignal<BiliDownloadEntryInfo>([]);
  final downloadList = <BiliDownloadEntryInfo>[];
  DownloadIndex? _index;
  DownloadIndex get index => _index ??= DownloadIndex(downloadList);

  int? get curCid => curDownload.peek()?.cid;
  final curDownload = Signal<BiliDownloadEntryInfo?>(null);

  late final Future<void> waitForInitialization;

  final Signal<bool> _cachePlayInfo;
  bool get cachePlayInfo => _cachePlayInfo.value;
  void toggleCachePlayInfo() {
    _cachePlayInfo.invert();
    prefs.write(K.cachePlayInfo.to(cachePlayInfo));
  }

  Future<DownloadSnapshot> _read(String root) => appPerformance.measure(
    Operation.downloadScan,
    () => _scan(root),
    classify: (snapshot) =>
        snapshot.invalid == 0 ? Outcome.success : Outcome.incomplete,
  );

  Future<void> _initialize() async {
    try {
      final result = await _read(_directory);
      if (!_stopped) _publish(_directory, result);
    } catch (error) {
      _onReadFailure?.call(error.runtimeType);
    }
  }

  void _publish(String root, DownloadSnapshot snapshot) {
    _directory = root;
    downloadList
      ..clear()
      ..addAll(snapshot.completed);
    _index = null;
    curDownload.value = null;
    waitDownloadQueue.value = [...snapshot.waiting];
    changes.publish();
  }

  /// A slow scan cannot commit over a more recent selection. The old queue
  /// remains live until a new root is readable and ready for publication.
  Future<DownloadSnapshot?> changeDirectory(String root) async {
    final revision = ++_revision;
    if (_stopped) return null;
    if (path.equals(_directory, root)) {
      // The persisted choice may still be an offline removable disk even
      // though startup fell back to the default location.
      final handled = await _downloadLock.synchronized(() async {
        if (_stopped || revision != _revision) return true;
        if (!path.equals(_directory, root)) return false;
        await _saveDirectory(root);
        return true;
      });
      if (handled) return null;
    }
    final DownloadSnapshot snapshot;
    try {
      snapshot = await _read(root);
    } catch (error) {
      if (_stopped || revision != _revision) return null;
      _onReadFailure?.call(error.runtimeType);
      rethrow;
    }
    return _downloadLock.synchronized(() async {
      if (_stopped || revision != _revision || path.equals(_directory, root)) {
        return null;
      }
      final previous = curDownload.value;
      final resume = previous != null && previous.status.isDownloading;
      var committed = false;
      _changing = true;
      try {
        await Future.wait([_lane.stop(), _updates.cancel()]);
        await _store.flush();
        if (_stopped || revision != _revision) return null;
        await _saveDirectory(root);
        if (_stopped || revision != _revision) {
          if (!_stopped) await _saveDirectory(_directory);
          return null;
        }
        _publish(root, snapshot);
        committed = true;
        return snapshot;
      } finally {
        _changing = false;
        if (!committed && resume && !_stopped) {
          unawaited(queueDownload(previous));
        }
      }
    });
  }

  void downloadVideo({
    required Part page,
    VideoDetailData? videoDetail,
    ugc.EpisodeItem? videoArc,
    required VideoQuality videoQuality,
    AudioQuality? audioQuality,
    SeasonInfo? seasonInfo,
  }) {
    final cid = page.cid!;
    if (downloadList.indexWhere((e) => e.cid == cid) != -1) {
      return;
    }
    if (waitDownloadQueue.indexWhere((e) => e.cid == cid) != -1) {
      return;
    }
    final pageData = PageInfo(
      cid: cid,
      page: page.page!,
      from: page.from,
      part: page.part,
      vid: page.vid,
      hasAlias: false,
      tid: 0,
      width: 0,
      height: 0,
      rotate: 0,
      downloadTitle: '视频已缓存完成',
      downloadSubtitle: videoDetail?.title ?? videoArc!.title,
    );
    final currentTime = DateTime.now().millisecondsSinceEpoch;
    final entry = BiliDownloadEntryInfo(
      mediaType: 2,
      hasDashAudio: false,
      isCompleted: false,
      totalBytes: 0,
      downloadedBytes: 0,
      title: videoDetail?.title ?? videoArc!.title!,
      typeTag: videoQuality.code.toString(),
      cover: (videoDetail?.pic ?? videoArc!.cover!).http2https,
      preferedVideoQuality: videoQuality.code,
      preferedAudioQuality: audioQuality?.code,
      qualityPithyDescription: videoQuality.desc,
      guessedTotalBytes: 0,
      totalTimeMilli: (page.duration ?? 0) * 1000,
      danmakuCount:
          videoDetail?.stat?.danmaku ?? videoArc?.arc?.stat?.danmaku ?? 0,
      timeUpdateStamp: currentTime,
      timeCreateStamp: currentTime,
      canPlayInAdvance: true,
      interruptTransformTempFile: false,
      avid: videoDetail?.aid ?? videoArc!.aid!,
      spid: 0,
      seasonId: null,
      ep: null,
      source: null,
      bvid: videoDetail?.bvid ?? videoArc!.bvid!,
      ownerId: videoDetail?.owner?.mid ?? videoArc?.arc?.author?.mid,
      ownerName: videoDetail?.owner?.name ?? videoArc?.arc?.author?.name,
      pageData: pageData,
      seasonInfo: seasonInfo,
    );
    _createDownload(entry);
  }

  void downloadBangumi({
    required int index,
    required PgcInfoModel pgcItem,
    required pgc.EpisodeItem episode,
    required VideoQuality quality,
    AudioQuality? audioQuality,
  }) {
    final cid = episode.cid!;
    if (downloadList.indexWhere((e) => e.cid == cid) != -1) {
      return;
    }
    if (waitDownloadQueue.indexWhere((e) => e.cid == cid) != -1) {
      return;
    }
    final currentTime = DateTime.now().millisecondsSinceEpoch;
    final source = SourceInfo(
      avId: episode.aid!,
      cid: cid,
    );
    final ep = EpInfo(
      avId: source.avId,
      page: index,
      danmaku: source.cid,
      cover: episode.cover!,
      episodeId: episode.id!,
      index: episode.title!,
      indexTitle: episode.longTitle ?? '',
      showTitle: episode.showTitle,
      from: episode.from ?? 'bangumi',
      seasonType: pgcItem.type ?? (episode.from == 'pugv' ? -1 : 0),
      width: 0,
      height: 0,
      rotate: 0,
      link: episode.link ?? '',
      bvid: episode.bvid ?? IdUtils.av2bv(source.avId),
      sortIndex: index,
    );
    final entry = BiliDownloadEntryInfo(
      mediaType: 2,
      hasDashAudio: false,
      isCompleted: false,
      totalBytes: 0,
      downloadedBytes: 0,
      title: pgcItem.seasonTitle ?? pgcItem.title ?? '',
      typeTag: quality.code.toString(),
      cover: episode.cover!,
      preferedVideoQuality: quality.code,
      preferedAudioQuality: audioQuality?.code,
      qualityPithyDescription: quality.desc,
      guessedTotalBytes: 0,
      totalTimeMilli:
          (episode.duration ?? 0) *
          (episode.from == 'pugv' ? 1000 : 1), // pgc millisec,, pugv sec
      danmakuCount: pgcItem.stat?.danmaku ?? 0,
      timeUpdateStamp: currentTime,
      timeCreateStamp: currentTime,
      canPlayInAdvance: true,
      interruptTransformTempFile: false,
      spid: 0,
      seasonId: pgcItem.seasonId!.toString(),
      bvid: episode.bvid ?? IdUtils.av2bv(source.avId),
      avid: source.avId,
      ep: ep,
      source: source,
      ownerId: pgcItem.upInfo?.mid,
      ownerName: pgcItem.upInfo?.uname,
      pageData: null,
    );
    _createDownload(entry);
  }

  Future<void> _createDownload(BiliDownloadEntryInfo entry) =>
      _downloadLock.synchronized(() => _insert(entry));

  Future<void> _insert(BiliDownloadEntryInfo entry) async {
    if (_stopped ||
        index.entryByCid(entry.cid) != null ||
        waitDownloadQueue.any((e) => e.cid == entry.cid)) {
      return;
    }
    final entryDir = await _getDownloadEntryDir(entry);
    if (_stopped) return;
    entry
      ..pageDirPath = entryDir.parent.path
      ..entryDirPath = entryDir.path
      ..status = DownloadStatus.wait;
    await _store.save(entry);
    if (_stopped) return;
    waitDownloadQueue.add(entry);
    changes.publish();
    if (!_lane.busy) {
      queueDownload(entry);
    }
  }

  Future<Directory> _getDownloadEntryDir(BiliDownloadEntryInfo entry) async {
    late final String dirName;
    late final String pageDirName;
    if (entry.ep case final ep?) {
      dirName = 's_${entry.seasonId}';
      pageDirName = ep.episodeId.toString();
    } else if (entry.pageData case final page?) {
      dirName = entry.avid.toString();
      pageDirName = 'c_${page.cid}';
    }
    final pageDir = Directory(
      path.join(await _getDownloadPath(), dirName, pageDirName),
    );
    if (!pageDir.existsSync()) {
      await pageDir.create(recursive: true);
    }
    return pageDir;
  }

  Future<String> _getDownloadPath() async {
    final dir = Directory(_directory);
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  bool _stopped = false;
  Future<void>? _closing;
  Future<void> stop() => _closing ??= _stop();

  Future<void> _stop() async {
    _stopped = true;
    _revision++;
    try {
      await Future.wait([_lane.stop(), _updates.cancel()]);
      await _downloadLock.synchronized(_store.close);
    } finally {
      changes.dispose();
    }
  }

  bool _waiting(BiliDownloadEntryInfo entry) =>
      waitDownloadQueue.peek().any((e) => identical(e, entry));
  bool _available(BiliDownloadEntryInfo entry) =>
      !_stopped && !_changing && !_deleting.contains(entry);

  Future<void> queueDownload(BiliDownloadEntryInfo entry) {
    if (!_available(entry) || !_waiting(entry)) return Future.value();
    return _lane.start(entry, _run);
  }

  Future<void> _run(DownloadAttempt job) async {
    final entry = job.entry;
    if (!_available(entry) || !_waiting(entry) || job.cancelled) return;
    curDownload.value = entry;
    waitDownloadQueue.notifyMutation();
    void status(DownloadStatus next) {
      if (job.cancelled || !identical(curDownload.peek(), entry)) return;
      entry.status = next;
      curDownload.notifyMutation();
    }

    DownloadStatus result;
    try {
      result = await _worker.run(
        job,
        cachePlayInfo: cachePlayInfo,
        save: () => _store.save(entry),
        status: status,
        progress: (progress, total) {
          if (!identical(curDownload.peek(), entry)) return;
          if (total > 0) entry.totalBytes = total;
          entry.downloadedBytes = progress;
          curDownload.notifyMutation();
          if (!job.cancelled) _store.checkpoint(entry);
        },
      );
    } catch (_) {
      result = DownloadStatus.failDownload;
    }
    if (job.delete) return;
    if (job.cancelled) result = DownloadStatus.pause;
    if (result == DownloadStatus.completed) {
      entry.downloadedBytes = entry.totalBytes;
      try {
        await appPerformance.measure(
          Operation.downloadCommit,
          () => _store.save(entry, complete: true),
        );
      } catch (_) {
        result = DownloadStatus.failDownload;
      }
    } else {
      try {
        await _store.save(entry);
      } catch (_) {
        result = DownloadStatus.failDownload;
      }
    }
    if (job.delete) return;
    entry.status = result;
    if (result == DownloadStatus.completed) {
      entry.isCompleted = true;
      if (!_waiting(entry)) return;
      waitDownloadQueue.removeWhere((item) => identical(item, entry));
      downloadList.insert(0, entry);
      _index = null;
      if (identical(curDownload.peek(), entry)) curDownload.value = null;
      changes.publish();
      if (!job.cancelled && identical(_lane.selected, entry)) nextDownload();
    } else if (identical(curDownload.peek(), entry)) {
      curDownload.notifyMutation();
    }
  }

  void nextDownload() {
    if (_stopped || _changing) return;
    final next = waitDownloadQueue.peek().where(_available).firstOrNull;
    if (next != null) unawaited(queueDownload(next));
  }

  Future<void> cancelDownload({
    required bool isDelete,
    bool downloadNext = false,
  }) async {
    final previous = curDownload.peek();
    final pending = _lane.stop(deleting: isDelete);
    if (previous != null && previous.status.isDownloading) {
      previous.status = DownloadStatus.pause;
      curDownload.notifyMutation();
    }
    await pending;
    if (isDelete && identical(previous, curDownload.peek()) && !_lane.busy) {
      curDownload.value = null;
    }
    if (downloadNext && !_lane.busy) nextDownload();
  }

  Future<bool> _refresh(BiliDownloadEntryInfo entry, DownloadPart part) async {
    if (!_available(entry) ||
        !downloadList.any((item) => identical(item, entry))) {
      return false;
    }
    final ok = await _updates.refresh(entry, part);
    if (ok && part == DownloadPart.season) _index = null;
    return ok;
  }

  Future<bool> updateDanmaku(BiliDownloadEntryInfo entry) =>
      _refresh(entry, DownloadPart.danmaku);
  Future<bool> updateSegments(BiliDownloadEntryInfo entry) => _refresh(
    entry,
    entry.ep != null ? DownloadPart.volume : DownloadPart.segments,
  );
  Future<bool> updateVolume(BiliDownloadEntryInfo entry) =>
      _refresh(entry, DownloadPart.volume);
  Future<bool> updatePlayInfo(BiliDownloadEntryInfo entry) =>
      _refresh(entry, DownloadPart.playInfo);
  Future<bool> updateSeasonInfo(
    BiliDownloadEntryInfo entry, {
    bool refresh = false,
  }) async {
    if (entry.pageData == null) return true;
    final ok = await _refresh(entry, DownloadPart.season);
    if (refresh) refreshIfUpdated(ok);
    return ok;
  }

  void refreshIfUpdated(bool isSuccess) {
    if (isSuccess && !_stopped) changes.publish();
  }

  Future<void> deleteDownload({
    required BiliDownloadEntryInfo entry,
    bool removeList = false,
    bool removeQueue = false,
    bool refresh = true,
    bool downloadNext = true,
  }) async {
    if (!_available(entry) || !_deleting.add(entry)) return;
    final active =
        identical(_lane.selected, entry) ||
        identical(curDownload.peek(), entry);
    try {
      final drain = _lane.stop(only: entry, deleting: true);
      await _downloadLock.synchronized(() async {
        await Future.wait([drain, _updates.cancel(only: entry)]);
        if (_stopped ||
            (!_waiting(entry) &&
                !downloadList.any((item) => identical(item, entry)))) {
          return;
        }
        await _store.flush();
        if (removeList) {
          downloadList.removeWhere((item) => identical(item, entry));
          _index = null;
        }
        if (removeQueue) {
          waitDownloadQueue.removeWhere((item) => identical(item, entry));
        }
        if (identical(curDownload.peek(), entry)) curDownload.value = null;
        final folder = Directory(entry.entryDirPath);
        if (folder.existsSync()) await folder.tryDel(recursive: true);
        final parent = Directory(entry.pageDirPath);
        if (parent.existsSync() && await parent.list().isEmpty) {
          await parent.tryDel();
        }
        if (refresh) changes.publish();
      });
    } finally {
      _deleting.remove(entry);
    }
    if (active && downloadNext && !_lane.busy) nextDownload();
  }

  Future<void> deletePage({
    required String pageDirPath,
    bool refresh = true,
  }) async {
    // A group can also contain unfinished parts. Removing a library page
    // must not delete an active writer's directory.
    final entries = downloadList
        .where((e) => e.pageDirPath == pageDirPath)
        .toList();
    for (final entry in entries) {
      await deleteDownload(
        entry: entry,
        removeList: true,
        refresh: false,
        downloadNext: false,
      );
    }
    if (refresh) changes.publish();
  }

  static String get _exportBasePath =>
      path.join('/storage/emulated/0/Download', 'PiliNaraFuture');

  static Future<String> exportEntry(
    BiliDownloadEntryInfo entry,
    ValueChanged<double>? onProgress,
  ) async {
    final srcDir = Directory(entry.entryDirPath);
    if (!srcDir.existsSync()) throw '缓存目录不存在';

    final baseDir = Directory(_exportBasePath);
    if (!baseDir.existsSync()) await baseDir.create(recursive: true);

    final nomedia = File(path.join(_exportBasePath, '.nomedia'));
    if (!nomedia.existsSync()) await nomedia.create();

    final dirName = _sanitizeDirName(entry.title, entry.avid);
    final subDirName = path.basename(entry.entryDirPath);
    final destDir = Directory(path.join(_exportBasePath, dirName, subDirName));
    final destPath = destDir.path;

    if (destDir.existsSync() && !await _dirHasDifference(srcDir, destDir)) {
      return destPath;
    }

    final totalSize = await _dirSize(srcDir);
    int copiedSize = 0;

    await _copyDir(srcDir, destDir, (fileCopied) {
      copiedSize += fileCopied;
      if (totalSize > 0) onProgress?.call(copiedSize / totalSize);
    });

    return destPath;
  }

  static Future<void> _copyDir(
    Directory src,
    Directory dest,
    void Function(int bytesCopied) onProgress,
  ) async {
    if (!dest.existsSync()) await dest.create(recursive: true);
    await for (final entity in src.list()) {
      if (entity is File) {
        final target = File(path.join(dest.path, path.basename(entity.path)));
        if (!target.existsSync() ||
            target.lengthSync() != entity.lengthSync()) {
          await entity.copy(target.path);
        }
        onProgress(entity.lengthSync());
      } else if (entity is Directory) {
        await _copyDir(
          entity,
          Directory(path.join(dest.path, path.basename(entity.path))),
          onProgress,
        );
      }
    }
  }

  static Future<int> _dirSize(Directory dir) async {
    int size = 0;
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) size += await entity.length();
    }
    return size;
  }

  static Future<bool> _dirHasDifference(
    Directory src,
    Directory dest,
  ) async {
    await for (final entity in src.list(recursive: true)) {
      if (entity is! File) continue;
      final relPath = path.relative(entity.path, from: src.path);
      final target = File(path.join(dest.path, relPath));
      if (!target.existsSync()) return true;
      final diff = (await entity.length()) - (await target.length());
      if (diff.abs() > 1024) return true;
      if (diff == 0) continue;
      if (target.lastModifiedSync().isBefore(entity.lastModifiedSync())) {
        return true;
      }
    }
    return false;
  }

  static String _sanitizeDirName(String title, int avid) {
    final clean = title
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .trim();
    return '${clean.isEmpty ? 'video' : clean}_$avid';
  }
}

/// Subscription changes during dispatch (e.g. a page closing) are supported.
final class DownloadChanges extends ChangeNotifier {
  bool _closed = false;
  void publish() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    if (_closed) return;
    _closed = true;
    super.dispose();
  }
}
