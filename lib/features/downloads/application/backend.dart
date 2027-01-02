import 'package:dio/dio.dart';

import 'package:pilinarafuture/features/downloads/domain/media.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/observability/report.dart';

enum DownloadPart { danmaku, segments, volume, playInfo, season }

typedef DownloadProgress = void Function(int received, int total);

abstract interface class DownloadBackend {
  Future<bool> danmaku(BiliDownloadEntryInfo entry, CancelToken token);
  Future<OfflineMedia> resolve(BiliDownloadEntryInfo entry, CancelToken token);
  Future<void> prepare(
    BiliDownloadEntryInfo entry,
    OfflineMedia media,
    CancelToken token, {
    required bool cachePlayInfo,
  });
  Future<Outcome> transfer(
    BiliDownloadEntryInfo entry,
    OfflineTrack track,
    CancelToken token, {
    DownloadProgress? progress,
  });
  Future<bool> refresh(
    BiliDownloadEntryInfo entry,
    DownloadPart part,
    CancelToken token,
  );
}
