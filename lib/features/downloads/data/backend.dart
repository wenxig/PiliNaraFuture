import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/features/downloads/application/backend.dart';
import 'package:pilinarafuture/features/downloads/data/attachments.dart';
import 'package:pilinarafuture/features/downloads/data/media_file.dart';
import 'package:pilinarafuture/features/downloads/domain/media.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/download.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/storage/replace_file.dart';

final class OfflineFiles implements DownloadBackend {
  final _attachments = DownloadAttachments();

  @override
  Future<bool> danmaku(BiliDownloadEntryInfo entry, CancelToken token) =>
      _attachments.danmaku(entry, token);

  @override
  Future<OfflineMedia> resolve(
    BiliDownloadEntryInfo entry,
    CancelToken token,
  ) => DownloadHttp.getVideoUrl(
    entry: entry,
    ep: entry.ep,
    pageData: entry.pageData,
    cancelToken: token,
  );

  String _directory(BiliDownloadEntryInfo entry) =>
      path.join(entry.entryDirPath, entry.typeTag!);

  @override
  Future<void> prepare(
    BiliDownloadEntryInfo entry,
    OfflineMedia media,
    CancelToken token, {
    required bool cachePlayInfo,
  }) async {
    final folder = await Directory(_directory(entry)).create(recursive: true);
    if (token.isCancelled) return;
    await Future.wait([
      replaceText(
        File(path.join(folder.path, 'index.json')),
        jsonEncode(media.info.toJson()),
      ),
      _attachments.prepare(entry, media, token, cachePlayInfo: cachePlayInfo),
    ]);
  }

  @override
  Future<Outcome> transfer(
    BiliDownloadEntryInfo entry,
    OfflineTrack track,
    CancelToken token, {
    DownloadProgress? progress,
  }) => downloadMediaFile(
    client: biliHttp.resources,
    url: track.url,
    path: path.join(_directory(entry), track.file),
    cancellation: token,
    onReceiveProgress: progress,
  );

  @override
  Future<bool> refresh(
    BiliDownloadEntryInfo entry,
    DownloadPart part,
    CancelToken token,
  ) => switch (part) {
    .danmaku => _attachments.danmaku(entry, token, refresh: true),
    .segments => _attachments.segments(entry, token),
    .volume => _attachments.volume(entry, token),
    .playInfo => _attachments.playInfo(entry, token),
    .season => _attachments.season(entry, token),
  };
}
