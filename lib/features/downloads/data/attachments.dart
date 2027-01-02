import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart' show CancelToken;
import 'package:path/path.dart' as path;
import 'package:synchronized/synchronized.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/downloads/domain/media.dart';
import 'package:pilinarafuture/features/subtitles/data/source.dart';
import 'package:pilinarafuture/grpc/dm.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/sponsor_block.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/danmaku/segment.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/playback_meta.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/replace_file.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

/// Supplemental files belong to a single offline entry. Preparation and
/// manual refresh share the same parsers, file names and concurrency limits.
final class DownloadAttachments {
  final _danmakuLock = Lock();
  static const _parallel = 4;

  Future<bool> danmaku(
    BiliDownloadEntryInfo entry,
    CancelToken token, {
    bool refresh = false,
  }) => _danmakuLock.synchronized(() async {
    if (token.isCancelled) return false;
    final file = File(path.join(entry.entryDirPath, MediaFiles.danmakuName));
    if (!refresh && file.existsSync()) return true;
    final count = DanmakuSegment.count(entry.totalTimeMilli);
    if (count <= 0 || token.isCancelled) return false;
    final cid = entry.cid;
    final first = (await DmGrpc.dmSegMobile(
      cid: cid,
      segmentIndex: 1,
      cancelToken: token,
    )).dataOrNull;
    if (first == null) return false;
    for (var start = 2; start <= count; start += _parallel) {
      if (token.isCancelled) return false;
      final results = await Future.wait([
        for (var i = start; i <= count && i < start + _parallel; i++)
          DmGrpc.dmSegMobile(cid: cid, segmentIndex: i, cancelToken: token),
      ]);
      for (final response in results) {
        final part = response.dataOrNull;
        if (part == null) return false;
        first.elems.addAll(part.elems);
      }
    }
    if (token.isCancelled) return false;
    await replaceBytes(file, first.writeToBuffer());
    return true;
  });

  Future<void> prepare(
    BiliDownloadEntryInfo entry,
    OfflineMedia media,
    CancelToken token, {
    required bool cachePlayInfo,
  }) async {
    await Future.wait([
      _cover(entry, token),
      _playback(entry, media, token),
      if (cachePlayInfo) playInfo(entry, token),
    ]);
  }

  Future<bool> _cover(BiliDownloadEntryInfo entry, CancelToken token) async {
    try {
      final dest = File(path.join(entry.entryDirPath, MediaFiles.coverName));
      if (dest.existsSync()) return true;
      final cached = (await CacheManager.manager.getFileFromCache(entry.cover))
          ?.file;
      if (token.isCancelled) return false;
      await replaceFile(dest, (temp) async {
        if (cached != null) {
          await cached.copy(temp.path);
        } else {
          await biliHttp.resources.download(
            entry.cover,
            temp.path,
            cancelToken: token,
          );
        }
        if (token.cancelError case final error?) throw error;
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<LoadingState<List<SegmentItemModel>>> _segments(
    BiliDownloadEntryInfo entry,
    CancelToken token,
  ) => SponsorBlock.getSkipSegments(
    bvid: entry.bvid,
    cid: entry.cid,
    cancelToken: token,
  );

  Future<bool> segments(BiliDownloadEntryInfo entry, CancelToken token) async {
    final result = await _segments(entry, token);
    final items = result.dataOrNull;
    if (items == null || token.isCancelled) return false;
    if (items.isNotEmpty) entry.segments = items;
    return true;
  }

  Future<bool> _playback(
    BiliDownloadEntryInfo entry,
    OfflineMedia media,
    CancelToken token,
  ) async {
    try {
      final file = File(
        path.join(entry.entryDirPath, MediaFiles.playbackMetaName),
      );
      DownloadPlaybackMeta? previous;
      if (file.existsSync()) {
        try {
          previous = DownloadPlaybackMeta.fromJson(
            jsonDecode(await file.readAsString()) as Map<String, dynamic>,
          );
        } on FormatException {
          // A legacy or damaged sidecar can be rebuilt from the response.
        } on TypeError {
          previous = null;
        }
      }
      if (token.isCancelled) return false;
      final fetchedAt = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final sponsor = prefs.read(K.enableSponsorBlock)
          ? (await _segments(entry, token)).dataOrNull
          : null;
      if (token.isCancelled) return false;
      // The entry and playback sidecar used to request the same UGC data
      // separately. Both now consume one response.
      if (entry.pageData != null && sponsor != null && sponsor.isNotEmpty) {
        entry.segments = sponsor;
      }
      DownloadPlaybackSkipSegments? convert(List<SegmentItemModel>? items) =>
          items == null || items.isEmpty
          ? null
          : DownloadPlaybackSkipSegments(
              fetchedAt: fetchedAt,
              items: items
                  .map(DownloadPlaybackSkipSegment.fromSegmentItemModel)
                  .toList(),
            );
      final meta = DownloadPlaybackMeta(
        chapters: previous?.chapters,
        sponsorBlock: convert(sponsor) ?? previous?.sponsorBlock,
        clipInfo: convert(media.clips) ?? previous?.clipInfo,
      );
      if (meta.isEmpty) {
        if (file.existsSync()) await file.tryDel();
      } else {
        await replaceText(file, jsonEncode(meta.toJson()));
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> playInfo(BiliDownloadEntryInfo entry, CancelToken token) async {
    try {
      final response = (await VideoHttp.playInfo(
        bvid: entry.bvid,
        cid: entry.cid,
        seasonId: entry.seasonId,
        epId: entry.ep?.episodeId,
        cancelToken: token,
      )).dataOrNull;
      if (response == null || token.isCancelled) return false;
      if (response.viewPoints case final points? when points.isNotEmpty) {
        entry.viewPoints = points;
      }
      final subtitles =
          response.subtitle?.subtitles ??
          (!activeAccounts.main.isLogin
              ? DmGrpc.dmViewToSubtitle(
                  (await DmGrpc.dmView(
                    entry.avid,
                    entry.cid,
                    cancelToken: token,
                  )).dataOrNull,
                )
              : null);
      if (subtitles == null || subtitles.isEmpty) return true;
      final available = <Subtitle>[];
      for (final batch in subtitles.mapChunked(
        _parallel,
        (sub) => _subtitle(entry, sub, token),
      )) {
        final files = await Future.wait(batch);
        if (token.isCancelled) return false;
        available.addAll(files.whereType<Subtitle>());
      }
      final complete = available.length == subtitles.length;
      if (available.isNotEmpty) {
        final ids = available.map((s) => s.id).toSet();
        available.addAll(
          entry.subtitles?.where((s) => !ids.contains(s.id)) ?? const [],
        );
        entry.subtitles = available..sort();
      }
      return complete;
    } catch (_) {
      return false;
    }
  }

  Future<Subtitle?> _subtitle(
    BiliDownloadEntryInfo entry,
    Subtitle sub,
    CancelToken token,
  ) async {
    try {
      if (token.isCancelled ||
          sub.id == null ||
          sub.subtitleUrl?.isNotEmpty != true) {
        return null;
      }
      final bytes = await subtitleSource.bytes(
        sub.subtitleUrl!,
        cancelToken: token,
      );
      if (bytes == null || token.isCancelled) return null;
      final file = File(sub.toPath(entry.entryDirPath));
      await file.parent.create(recursive: true);
      if (token.isCancelled) return null;
      await replaceBytes(file, bytes);
      return sub.toLocal(entry.entryDirPath);
    } catch (_) {
      return null;
    }
  }

  Future<bool> volume(BiliDownloadEntryInfo entry, CancelToken token) async {
    final response = (await VideoHttp.videoUrl(
      avid: entry.avid,
      bvid: entry.bvid,
      cid: entry.cid,
      seasonId: entry.seasonId,
      epid: entry.ep?.episodeId,
      qn: entry.preferedVideoQuality,
      tryLook: false,
      videoType: switch (entry.ep) {
        EpInfo(from: 'pugv') => .pugv,
        EpInfo() => .pgc,
        null => .ugc,
      },
      voiceBalance: true,
      cancelToken: token,
    )).dataOrNull;
    if (token.isCancelled || response == null) return false;
    if (response.clipInfoList case final list?
        when entry.ep != null && list.isNotEmpty) {
      entry.segments = list;
    }
    if (response.volume case final value?) entry.volume = value;
    return true;
  }

  Future<bool> season(BiliDownloadEntryInfo entry, CancelToken token) async {
    if (entry.pageData == null) return true;
    final response = (await VideoHttp.videoIntro(
      bvid: entry.bvid,
      cancelToken: token,
    )).dataOrNull;
    if (response == null || token.isCancelled) return false;
    if (response.hasSeason) {
      var index = 0;
      for (final section in response.ugcSeason!.sections!) {
        for (final episode in section.episodes!) {
          if (episode.bvid == entry.bvid) {
            entry.seasonInfo = response.seasonInfo(index);
            return true;
          }
          index++;
        }
      }
    }
    return true;
  }
}
