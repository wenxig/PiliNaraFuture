import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode_base.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Information owned by the playback session even when no detail page is
/// mounted (e.g. while a floating player is keeping the session alive).
abstract interface class VideoIntroduction {
  void start();
  void cancelTimer();
  void dispose();
  ReadonlySignal<VideoDetailData> get videoDetail;
  ReadonlySignal<int> get cid;
}

abstract interface class PartIntroduction implements VideoIntroduction {
  Future<bool> onChangeEpisode(
    BaseEpisodeItem item, {
    bool manual = false,
    Duration? seekTo,
  });
}

abstract interface class SeriesIntroduction implements VideoIntroduction {
  PgcInfoModel get pgcItem;
  int get epId;
  List<EpisodeItem> get episodes;
}
