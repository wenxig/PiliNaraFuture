import 'dart:async';
import 'dart:convert' show jsonDecode, jsonEncode;
import 'dart:io' show Directory, File;

import 'package:flutter/foundation.dart'
    show kDebugMode, debugPrint, ChangeNotifier, ValueChanged;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:path/path.dart' as path;
import 'package:synchronized/synchronized.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/downloads/data/download_directory.dart';
import 'package:pilinarafuture/features/subtitles/data/source.dart';
import 'package:pilinarafuture/grpc/dm.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/download.dart';
import 'package:pilinarafuture/http/sponsor_block.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/bili_download_media_file_info.dart';
import 'package:pilinarafuture/models_new/download/playback_meta.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart'
    as pgc;
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart'
    as ugc;
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/services/download/download_index.dart';
import 'package:pilinarafuture/services/download/download_manager.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/replace_file.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/danmaku_utils.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/write_buffer.dart';

// ref https://github.com/10miaomiao/bilimiao2/blob/master/bilimiao-download/src/main/java/cn/a10miaomiao/bilimiao/download/DownloadService.kt

class DownloadService {
  DownloadService({
    required this._directory,
    required this._saveDirectory,
    required bool cachePlayInfo,
    this._scan = DownloadDirectory.scan,
    this._onReadFailure,
  }) : _cachePlayInfo = signal(cachePlayInfo) {
    waitForInitialization = _downloadLock.synchronized(_initialize);
  }

  String _directory;
  String get directory => _directory;
  final Future<void> Function(String) _saveDirectory;
  final Future<DownloadSnapshot> Function(String) _scan;
  final void Function(Type)? _onReadFailure;
  int _revision = 0;
  static const _entryFile = DownloadDirectory.metadata;
  static const _indexFile = 'index.json';
  static const _maxDanmakuConcurrency = 4;

  final _downloadLock = Lock();
  final _entryWrites = CoalescingWriter<String, String>((entries) async {
    await Future.wait([
      for (final item in entries.entries)
        replaceText(File(item.key), item.value),
    ]);
  });

  /// 弹幕下载锁：批量更新时外层 Future.wait 会并发调用多次 downloadDanmaku，
  /// 此锁确保同一时间只有一个视频在下载弹幕，避免总并发超过 _maxDanmakuConcurrency。
  final _danmakuLock = Lock();

  final changes = DownloadChanges();
  final waitDownloadQueue = ListSignal<BiliDownloadEntryInfo>([]);
  final downloadList = <BiliDownloadEntryInfo>[];
  DownloadIndex? _index;
  DownloadIndex get index => _index ??= DownloadIndex(downloadList);

  int? _curCid;
  int? get curCid => _curCid;
  final curDownload = Signal<BiliDownloadEntryInfo?>(null);
  void _updateCurStatus(DownloadStatus status) {
    if (curDownload.value != null) {
      curDownload
        ..value!.status = status
        ..notifyMutation();
    }
  }

  DownloadManager? _downloadManager;
  DownloadManager? _audioDownloadManager;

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
    _curCid = null;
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
      try {
        await cancelDownload(isDelete: false, downloadNext: false);
        await _entryWrites.flush();
        if (_stopped || revision != _revision) return null;
        await _saveDirectory(root);
        _publish(root, snapshot);
        committed = true;
        return snapshot;
      } finally {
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
    final entryDirPath = entryDir.path;
    final entryJsonFile = File(path.join(entryDirPath, _entryFile));
    await replaceText(entryJsonFile, jsonEncode(entry.toJson()));
    entry
      ..pageDirPath = entryDir.parent.path
      ..entryDirPath = entryDirPath
      ..status = DownloadStatus.wait;
    waitDownloadQueue.add(entry);
    changes.publish();
    if (curDownload.value?.status.isDownloading != true) {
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

  /// Save partial files for the next launch without starting another transfer.
  Future<void> stop() async {
    _stopped = true;
    _revision++;
    await cancelDownload(isDelete: false, downloadNext: false);
    await _entryWrites.flush();
    changes.dispose();
  }

  Future<void> queueDownload(BiliDownloadEntryInfo entry) {
    return _downloadLock.synchronized(() => _prepareDownload(entry));
  }

  Future<void> _prepareDownload(BiliDownloadEntryInfo entry) async {
    if (_stopped || !waitDownloadQueue.contains(entry)) return;
    await _downloadManager?.cancel(isDelete: false);
    await _audioDownloadManager?.cancel(isDelete: false);
    _downloadManager = null;
    _audioDownloadManager = null;
    if (curDownload.value case final curEntry?) {
      if (curEntry.status.isDownloading) {
        curEntry.status = .pause;
      }
    }

    _curCid = entry.cid;
    curDownload.value = entry;
    waitDownloadQueue.notifyMutation();
    await _startDownload(entry);
  }

  Future<bool> downloadDanmaku({
    required BiliDownloadEntryInfo entry,
    bool isUpdate = false,
  }) async {
    final cid = entry.pageData?.cid ?? entry.source?.cid;
    if (cid == null) {
      return false;
    }
    return _danmakuLock.synchronized<bool>(() async {
      final danmakuFile = File(
        path.join(entry.entryDirPath, MediaFiles.danmakuName),
      );
      if (isUpdate || !danmakuFile.existsSync()) {
        try {
          if (!isUpdate) {
            _updateCurStatus(DownloadStatus.getDanmaku);
          }
          final seg = (entry.totalTimeMilli / DmUtils.segLength).ceil();
          if (seg <= 0) {
            throw StateError('Invalid danmaku segment count: $seg');
          }

          final danmaku = (await DmGrpc.dmSegMobile(
            cid: cid,
            segmentIndex: 1,
          )).data;
          for (var start = 2; start <= seg; start += _maxDanmakuConcurrency) {
            final end = start + _maxDanmakuConcurrency - 1;
            final responses = await Future.wait([
              for (var index = start; index <= seg && index <= end; index++)
                DmGrpc.dmSegMobile(cid: cid, segmentIndex: index),
            ]);
            for (final response in responses) {
              danmaku.elems.addAll(response.data.elems);
            }
            responses.clear();
          }
          await replaceBytes(danmakuFile, danmaku.writeToBuffer());

          return true;
        } catch (e) {
          if (!isUpdate) {
            _updateCurStatus(DownloadStatus.failDanmaku);
          }
          if (kDebugMode) SmartDialog.showToast(e.toString());
          return false;
        }
      }
      return true;
    });
  }

  Future<bool> _downloadCover({
    required BiliDownloadEntryInfo entry,
  }) async {
    try {
      final filePath = path.join(entry.entryDirPath, MediaFiles.coverName);
      if (File(filePath).existsSync()) {
        return true;
      }
      final file = (await CacheManager.manager.getFileFromCache(
        entry.cover,
      ))?.file;
      if (file != null) {
        await file.copy(filePath);
      } else {
        await biliHttp.resources.download(entry.cover, filePath);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<DownloadPlaybackSkipSegments?> _querySponsorBlockSegments({
    required BiliDownloadEntryInfo entry,
    required int fetchedAt,
  }) async {
    try {
      final res = await SponsorBlock.getSkipSegments(
        bvid: entry.bvid,
        cid: entry.cid,
      );
      switch (res) {
        case Success(:final response) when response.isNotEmpty:
          return DownloadPlaybackSkipSegments(
            fetchedAt: fetchedAt,
            items: response
                .map(DownloadPlaybackSkipSegment.fromSegmentItemModel)
                .toList(),
          );
        case Failure(:final code) when code != 404:
          if (kDebugMode) {
            debugPrint('download sponsorblock failed: $res');
          }
        default:
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('download sponsorblock exception: $e');
      }
    }
    return null;
  }

  Future<void> _writePlaybackMeta({
    required BiliDownloadEntryInfo entry,
    List<SegmentItemModel>? clipInfoList,
  }) async {
    try {
      final playbackMetaFile = File(
        path.join(entry.entryDirPath, MediaFiles.playbackMetaName),
      );
      DownloadPlaybackMeta? previous;
      if (playbackMetaFile.existsSync()) {
        try {
          previous = DownloadPlaybackMeta.fromJson(
            (jsonDecode(await playbackMetaFile.readAsString()) as Map)
                .cast<String, dynamic>(),
          );
        } catch (e) {
          if (kDebugMode) debugPrint('read playback meta failed: $e');
        }
      }
      final fetchedAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final sponsorBlock = Pref.enableSponsorBlock
          ? await _querySponsorBlockSegments(entry: entry, fetchedAt: fetchedAt)
          : null;
      final meta = DownloadPlaybackMeta(
        chapters: previous?.chapters,
        sponsorBlock: sponsorBlock ?? previous?.sponsorBlock,
        clipInfo: clipInfoList?.isNotEmpty == true
            ? DownloadPlaybackSkipSegments(
                fetchedAt: fetchedAt,
                items: clipInfoList!
                    .map(DownloadPlaybackSkipSegment.fromSegmentItemModel)
                    .toList(),
              )
            : previous?.clipInfo,
      );
      if (meta.isEmpty) {
        if (playbackMetaFile.existsSync()) {
          await playbackMetaFile.tryDel();
        }
        return;
      }
      await replaceText(playbackMetaFile, jsonEncode(meta.toJson()));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('write playback meta failed: $e');
      }
    }
  }

  /// 更新离线缓存里的空降/跳过片段（供「更新片段」菜单使用）
  ///
  /// 上游把片段存在 entry.segments（entry.json），本 fork 另有一套
  /// playback_meta.json，两者各自保留：这里只负责刷新 entry.segments。
  Future<bool> updateSegments(BiliDownloadEntryInfo entry) {
    if (entry.pageData != null) {
      return updateUgcSegments(entry);
    } else {
      return updatePgcSegmentsAndVolume(entry);
    }
  }

  Future<bool> updateUgcSegments(BiliDownloadEntryInfo entry) async {
    final res = await SponsorBlock.getSkipSegments(
      bvid: entry.bvid,
      cid: entry.pageData!.cid,
    );
    if (res case Success(:final response)) {
      if (response.isNotEmpty) {
        entry.segments = response;
        await _updateBiliDownloadEntryJson(entry);
      }
      return true;
    }
    return false;
  }

  Future<bool> updatePgcSegmentsAndVolume(BiliDownloadEntryInfo entry) async {
    final ep = entry.ep;
    if (ep == null) return false;
    final res = await VideoHttp.videoUrl(
      avid: entry.avid,
      bvid: entry.bvid,
      cid: entry.cid,
      seasonId: entry.seasonId,
      epid: ep.episodeId,
      qn: entry.preferedVideoQuality,
      tryLook: false,
      videoType: switch (ep.from) {
        'pugv' => .pugv,
        _ => .pgc,
      },
      voiceBalance: true,
    );
    if (res case Success(:final response)) {
      bool needsUpdate = false;

      final clipInfoList = response.clipInfoList;
      if (clipInfoList != null && clipInfoList.isNotEmpty) {
        entry.segments = clipInfoList;
        needsUpdate = true;
      }

      final volume = response.volume;
      if (volume != null) {
        entry.volume = volume;
        needsUpdate = true;
      }

      if (needsUpdate) {
        await _updateBiliDownloadEntryJson(entry);
      }
      return true;
    }
    return false;
  }

  Future<bool> updatePlayInfo(BiliDownloadEntryInfo entry) async {
    try {
      final res = await VideoHttp.playInfo(
        bvid: entry.bvid,
        cid: entry.cid,
        seasonId: entry.seasonId,
        epId: entry.ep?.episodeId,
      );
      if (res case Success(:final response)) {
        bool needsUpdate = false;

        final viewPoints = response.viewPoints;
        if (viewPoints != null && viewPoints.isNotEmpty) {
          entry.viewPoints = viewPoints;
          needsUpdate = true;
        }

        final subtitles =
            response.subtitle?.subtitles ??
            (!activeAccounts.main.isLogin
                ? DmGrpc.dmViewToSubtitle(
                    (await DmGrpc.dmView(
                      entry.avid,
                      entry.cid,
                    )).dataOrNull,
                  )
                : null);

        if (subtitles != null && subtitles.isNotEmpty) {
          final results = await Future.wait(
            subtitles.map((sub) => _downloadSubtitle(entry, sub)),
          );
          final available = <Subtitle>[];
          for (var i = 0; i < subtitles.length; i++) {
            if (results[i]) {
              available.add(subtitles[i].toLocal(entry.entryDirPath));
            }
          }
          if (available.isNotEmpty) {
            final ids = available.map((e) => e.id).toSet();
            available.addAll(
              entry.subtitles?.where((e) => !ids.contains(e.id)) ?? [],
            );
            entry.subtitles = available..sort();
            needsUpdate = true;
          }
          if (results.any((success) => !success)) {
            if (needsUpdate) await _updateBiliDownloadEntryJson(entry);
            return false;
          }
        }

        if (needsUpdate) {
          await _updateBiliDownloadEntryJson(entry);
        }

        return true;
      }
      return false;
    } catch (e, s) {
      if (kDebugMode) debugPrint('$e\n\n$s');
      return false;
    }
  }

  Future<bool> _downloadSubtitle(
    BiliDownloadEntryInfo entry,
    Subtitle sub,
  ) async {
    try {
      if (sub.id == null || sub.subtitleUrl?.isNotEmpty != true) return false;
      final bytes = await subtitleSource.bytes(sub.subtitleUrl!);
      if (bytes == null) return false;
      final file = File(sub.toPath(entry.entryDirPath));
      await file.parent.create(recursive: true);
      await replaceBytes(file, bytes);
      return true;
    } catch (e, s) {
      if (kDebugMode) debugPrint('$e\n\n$s');
      return false;
    }
  }

  Future<bool> updateVolume(BiliDownloadEntryInfo entry) {
    if (entry.pageData != null) {
      return updateUgcVolume(entry);
    } else {
      return updatePgcSegmentsAndVolume(entry);
    }
  }

  Future<bool> updateUgcVolume(BiliDownloadEntryInfo entry) async {
    assert(entry.ep == null);
    final res = await VideoHttp.videoUrl(
      avid: entry.avid,
      bvid: entry.bvid,
      cid: entry.cid,
      qn: entry.preferedVideoQuality,
      tryLook: false,
      videoType: .ugc,
      voiceBalance: true,
    );
    if (res case Success(:final response)) {
      final volume = response.volume;
      if (volume != null) {
        entry.volume = volume;
        await _updateBiliDownloadEntryJson(entry);
      }
      return true;
    }
    return false;
  }

  Future<bool> updateSeasonInfo(
    BiliDownloadEntryInfo entry, {
    bool refresh = false,
  }) {
    if (entry.pageData != null) {
      return updateUgcSeasonInfo(entry, refresh: refresh);
    } else {
      return Future.syncValue(true);
    }
  }

  void refreshIfUpdated(bool isSuccess) {
    if (isSuccess) changes.publish();
  }

  Future<bool> updateUgcSeasonInfo(
    BiliDownloadEntryInfo entry, {
    bool refresh = false,
  }) async {
    assert(entry.ep == null);
    try {
      final bvid = entry.bvid;
      final res = await VideoHttp.videoIntro(bvid: bvid);
      if (res case Success(:final response)) {
        if (response.hasSeason) {
          int indexInSeason = 0;
          for (final section in response.ugcSeason!.sections!) {
            for (final episode in section.episodes!) {
              if (episode.bvid == bvid) {
                entry.seasonInfo = response.seasonInfo(indexInSeason);
                _index = null;
                await _updateBiliDownloadEntryJson(entry);
                if (refresh) changes.publish();
                return true;
              }
              indexInSeason++;
            }
          }
        }
        return true;
      }
    } catch (_) {
      if (kDebugMode) rethrow;
    }
    return false;
  }

  Future<void> _startDownload(BiliDownloadEntryInfo entry) async {
    try {
      if (!await downloadDanmaku(entry: entry) || _stopped) {
        return;
      }

      // ugc segments
      if (entry.pageData != null && Pref.enableSponsorBlock) {
        updateUgcSegments(entry);
      }

      _updateCurStatus(DownloadStatus.getPlayUrl);

      // 上游的 DownloadHttp.getVideoUrl 会把 pgc 的 clipInfoList 写进 entry.segments，
      // 本 fork 改为经 DownloadVideoUrlResult 同时取回（供 playback_meta 使用），
      // 因此首次拿到片段时需要自己落盘一次 entry.json
      final noSegmentBefore = entry.segments == null;
      final noVolumeBefore = entry.volume == null;

      final qaBefore = entry.preferedVideoQuality;
      final downloadResult = await DownloadHttp.getVideoUrl(
        entry: entry,
        ep: entry.ep,
        source: entry.source,
        pageData: entry.pageData,
      );
      if (_stopped) return;
      final mediaFileInfo = downloadResult.mediaFileInfo;
      if (qaBefore != entry.preferedVideoQuality) {
        waitDownloadQueue.notifyMutation();
      }

      // pgc segments, volume
      if ((noSegmentBefore && entry.segments != null) ||
          (noVolumeBefore && entry.volume != null)) {
        await _updateBiliDownloadEntryJson(entry);
      }

      final videoDir = Directory(path.join(entry.entryDirPath, entry.typeTag));
      if (!videoDir.existsSync()) {
        await videoDir.create(recursive: true);
      }

      final mediaJsonFile = File(path.join(videoDir.path, _indexFile));
      await Future.wait([
        replaceText(mediaJsonFile, jsonEncode(mediaFileInfo.toJson())),
        _downloadCover(entry: entry),
        _writePlaybackMeta(
          entry: entry,
          clipInfoList: downloadResult.clipInfoList,
        ),
        if (cachePlayInfo) updatePlayInfo(entry),
      ]);

      if (_stopped || curDownload.value?.cid != entry.cid) {
        return;
      }

      switch (mediaFileInfo) {
        case Type1 mediaFileInfo:
          final first = mediaFileInfo.segmentList.first;
          _downloadManager = DownloadManager(
            client: biliHttp.resources,
            url: first.url,
            path: path.join(videoDir.path, MediaFiles.videoNameType1),
            onReceiveProgress: _onReceive,
            onDone: _onDone,
          );
          break;
        case Type2 mediaFileInfo:
          _downloadManager = DownloadManager(
            client: biliHttp.resources,
            url: mediaFileInfo.video.first.baseUrl,
            path: path.join(videoDir.path, MediaFiles.videoNameType2),
            onReceiveProgress: _onReceive,
            onDone: _onDone,
          );
          final audio = mediaFileInfo.audio;
          if (audio != null && audio.isNotEmpty) {
            _audioDownloadManager = DownloadManager(
              client: biliHttp.resources,
              url: audio.first.baseUrl,
              path: path.join(videoDir.path, MediaFiles.audioNameType2),
              onReceiveProgress: null,
              onDone: _onAudioDone,
            );
          }
          late final first = mediaFileInfo.video.first;
          entry.pageData
            ?..width = first.width
            ..height = first.height;
          entry.ep
            ?..width = first.width
            ..height = first.height;
          _updateBiliDownloadEntryJson(entry);
          break;
        default:
          break;
      }
    } catch (e, s) {
      _updateCurStatus(DownloadStatus.failPlayUrl);
      if (kDebugMode) {
        debugPrint('get download url error: $e\n\n$s');
      }
    }
  }

  Future<void> _updateBiliDownloadEntryJson(BiliDownloadEntryInfo entry) {
    return _entryWrites.put(
      path.join(entry.entryDirPath, _entryFile),
      jsonEncode(entry.toJson()),
    );
  }

  void _onReceive(int progress, int total) {
    if (curDownload.value case final entry?) {
      if (total > 0 && total != entry.totalBytes) {
        _updateBiliDownloadEntryJson(entry..totalBytes = total);
      }
      entry
        ..downloadedBytes = progress
        ..status = DownloadStatus.downloading;
      curDownload.notifyMutation();
    }
  }

  void _onDone([Object? error]) {
    if (_stopped) return;
    if (error != null) {
      _updateCurStatus(_downloadManager?.status ?? DownloadStatus.pause);
      return;
    }

    final status = switch (_audioDownloadManager?.status) {
      DownloadStatus.downloading => DownloadStatus.audioDownloading,
      DownloadStatus.failDownload => DownloadStatus.failDownloadAudio,
      _ => _downloadManager?.status ?? DownloadStatus.pause,
    };
    _updateCurStatus(status);

    if (curDownload.value case final curEntryInfo?) {
      curEntryInfo.downloadedBytes = curEntryInfo.totalBytes;
      if (status == DownloadStatus.completed) {
        _completeDownload();
      } else {
        _updateBiliDownloadEntryJson(curEntryInfo);
      }
    }
  }

  void _onAudioDone([Object? error]) {
    if (_stopped) return;
    if (_downloadManager?.status == DownloadStatus.completed) {
      if (error == null) {
        _completeDownload();
      } else {
        final status = _audioDownloadManager?.status ?? DownloadStatus.pause;
        _updateCurStatus(
          status == DownloadStatus.failDownload
              ? DownloadStatus.failDownloadAudio
              : status,
        );
      }
    }
  }

  Future<void> _completeDownload() async {
    final entry = curDownload.value;
    if (entry == null) {
      return;
    }
    entry
      ..downloadedBytes = entry.totalBytes
      ..isCompleted = true;
    await _updateBiliDownloadEntryJson(entry);
    if (!waitDownloadQueue.remove(entry)) return;
    downloadList.insert(0, entry);
    _index = null;
    changes.publish();
    if (!identical(curDownload.value, entry)) return;
    _curCid = null;
    curDownload.value = null;
    _downloadManager = null;
    _audioDownloadManager = null;
    nextDownload();
  }

  void nextDownload() {
    if (_stopped) return;
    if (waitDownloadQueue.isNotEmpty) {
      queueDownload(waitDownloadQueue.first);
    }
  }

  Future<void> deleteDownload({
    required BiliDownloadEntryInfo entry,
    bool removeList = false,
    bool removeQueue = false,
    bool refresh = true,
    bool downloadNext = true,
  }) async {
    if (removeList) {
      downloadList.remove(entry);
      _index = null;
    }
    if (removeQueue) {
      waitDownloadQueue.remove(entry);
    }
    if (curDownload.value?.cid == entry.cid) {
      await cancelDownload(
        isDelete: true,
        downloadNext: downloadNext,
      );
    }
    await _entryWrites.flush();
    final downloadDir = Directory(entry.pageDirPath);
    if (downloadDir.existsSync()) {
      if (!await downloadDir.lengthGte(2)) {
        await downloadDir.tryDel(recursive: true);
      } else {
        final entryDir = Directory(entry.entryDirPath);
        if (entryDir.existsSync()) {
          await entryDir.tryDel(recursive: true);
        }
      }
    }
    if (refresh) {
      changes.publish();
    }
  }

  Future<void> deletePage({
    required String pageDirPath,
    bool refresh = true,
  }) async {
    await _entryWrites.flush();
    await Directory(pageDirPath).tryDel(recursive: true);
    downloadList.removeWhere((e) => e.pageDirPath == pageDirPath);
    _index = null;
    if (refresh) {
      changes.publish();
    }
  }

  Future<void> cancelDownload({
    required bool isDelete,
    bool downloadNext = true,
  }) async {
    await _downloadManager?.cancel(isDelete: isDelete);
    await _audioDownloadManager?.cancel(isDelete: isDelete);
    _downloadManager = null;
    _audioDownloadManager = null;
    if (!isDelete) {
      final entry = curDownload.value;
      if (entry != null) {
        await _updateBiliDownloadEntryJson(entry);
      }
    }
    if (isDelete) {
      _curCid = null;
      curDownload.value = null;
    } else {
      _updateCurStatus(DownloadStatus.pause);
    }
    if (downloadNext) {
      nextDownload();
    }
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
