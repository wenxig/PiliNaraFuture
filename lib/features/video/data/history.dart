import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/playback/progress.dart';

Future<void> reportWatchProgress(ProgressVideo video, int seconds) =>
    VideoHttp.heartBeat(
      aid: video.aid,
      bvid: video.bvid,
      cid: video.cid,
      progress: seconds,
      epid: video.episode,
      seasonId: video.season,
      subType: video.subtype,
      videoType: video.type,
    );
