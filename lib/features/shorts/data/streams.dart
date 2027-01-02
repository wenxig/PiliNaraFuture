import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/playback/tracks.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

abstract final class ClipStreams {
  static Future<VideoDetailData?> intro(
    ShortsVideo video,
    CancelToken token,
  ) async {
    final res = await VideoHttp.videoIntro(
      bvid: video.bvid,
      cancelToken: token,
    );
    return res.dataOrNull;
  }

  static Future<MediaTracks?> tv(
    ShortsVideo video,
    int cid,
    CancelToken token,
  ) async {
    try {
      final res = await VideoHttp.tvPlayUrl(
        cid: cid,
        cancelToken: token,
        objectId: video.aid,
        playurlType: 1,
        qn: 64,
      );
      return switch (res) {
        Success(:final response) => _pickSource(response),
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  static Future<MediaTracks?> dash(
    ShortsVideo video,
    int cid,
    CancelToken token,
  ) async {
    try {
      final res = await VideoHttp.videoUrl(
        bvid: video.bvid,
        cid: cid,
        cancelToken: token,
        qn: 64,
        tryLook: false,
        videoType: VideoType.ugc,
      );
      return switch (res) {
        Success(:final response) => _pickSource(response),
        _ => null,
      };
    } catch (_) {
      return null;
    }
  }

  static MediaTracks? _pickSource(PlayUrlModel data) {
    final durl = data.durl;
    if (durl != null && durl.isNotEmpty) {
      final urls = durl.first.playUrls;
      if (urls.isNotEmpty) {
        return (video: VideoUtils.getCdnUrl(urls), audio: null);
      }
    }
    final videos = data.dash?.video;
    if (videos != null && videos.isNotEmpty) {
      final vUrls = videos.first.playUrls;
      if (vUrls.isEmpty) return null;
      String? audio;
      final audios = data.dash?.audio;
      if (audios != null && audios.isNotEmpty) {
        final aUrls = audios.first.playUrls;
        if (aUrls.isNotEmpty) audio = VideoUtils.getCdnUrl(aUrls);
      }
      return (video: VideoUtils.getCdnUrl(vUrls), audio: audio);
    }
    return null;
  }
}
