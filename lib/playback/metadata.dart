import 'dart:io' show File;

import 'package:audio_service/audio_service.dart';
import 'package:collection/collection.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart'
    show DetailItem;
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/data.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/system_controls.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';

Uri? _artwork(String? cover) {
  final url = safeThumbnailUrl(cover);
  if (PlatformUtils.isWindows && url.contains('@') && url.endsWith('.webp')) {
    return Uri.tryParse('${url.substring(0, url.length - '.webp'.length)}.jpg');
  }
  return Uri.tryParse(url);
}

extension TrackMetadata on MediaOwner {
  MediaTrack _track(
    int id,
    String title, {
    String? artist,
    Duration? duration,
    Uri? artwork,
    bool live = false,
  }) => (
    owner: this,
    item: MediaItem(
      id: '$id$tag',
      title: title,
      artist: artist,
      duration: duration,
      artUri: artwork,
      isLive: live,
    ),
  );

  MediaTrack videoTrack(VideoDetailData data, int cid) {
    final pages = data.pages;
    final multipart = pages != null && pages.length > 1;
    final part = multipart ? pages.firstWhereOrNull((e) => e.cid == cid) : null;
    return _track(
      cid,
      (multipart ? part?.part : data.title) ?? '',
      artist: data.owner?.name,
      duration: Duration(
        seconds: (multipart ? part?.duration : data.duration) ?? 0,
      ),
      artwork: _artwork(data.pic),
    );
  }

  MediaTrack episodeTrack(EpisodeItem data, int cid, String? artist) => _track(
    cid,
    data.showTitle ?? data.longTitle ?? data.title ?? '',
    artist: artist,
    duration: data.from == 'pugv'
        ? Duration(seconds: data.duration ?? 0)
        : Duration(milliseconds: data.duration ?? 0),
    artwork: _artwork(data.cover),
  );

  MediaTrack roomTrack(RoomInfoH5Data data, int roomId) => _track(
    roomId,
    data.roomInfo?.title ?? '',
    artist: data.anchorInfo?.baseInfo?.uname,
    artwork: _artwork(data.roomInfo?.cover),
    live: true,
  );

  MediaTrack partTrack(Part data, int cid, VideoDetailData video) => _track(
    cid,
    data.part ?? '',
    artist: video.owner?.name,
    duration: Duration(seconds: data.duration ?? 0),
    artwork: _artwork(video.pic),
  );

  MediaTrack listenTrack(DetailItem data, int cid) => _track(
    cid,
    data.arc.title,
    artist: data.owner.name,
    duration: Duration(seconds: data.arc.duration.toInt()),
    artwork: _artwork(data.arc.cover),
  );

  MediaTrack offlineTrack(BiliDownloadEntryInfo data) {
    final coverFile = File(path.join(data.entryDirPath, MediaFiles.coverName));
    return _track(
      data.cid,
      data.showTitle,
      artist: data.ownerName,
      duration: Duration(milliseconds: data.totalTimeMilli),
      artwork: coverFile.existsSync()
          ? coverFile.absolute.uri
          : _artwork(data.cover),
    );
  }
}
