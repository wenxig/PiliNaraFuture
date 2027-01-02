import 'package:pilinarafuture/models/dynamics/result.dart';

typedef PostCover = ({String? title, String url, String? bvid});

extension DynamicMedia on DynamicItemModel {
  DynamicArchiveModel? get attachedVideo {
    final major = modules.moduleDynamic?.major;
    return switch (type) {
      'DYNAMIC_TYPE_AV' => major?.archive,
      'DYNAMIC_TYPE_UGC_SEASON' => major?.ugcSeason,
      'DYNAMIC_TYPE_PGC' || 'DYNAMIC_TYPE_PGC_UNION' => major?.pgc,
      'DYNAMIC_TYPE_COURSES_SEASON' => major?.courses,
      _ => null,
    };
  }

  LivePlayInfo? get broadcast {
    final major = modules.moduleDynamic?.major;
    return switch (type) {
      'DYNAMIC_TYPE_LIVE_RCMD' => major?.liveRcmd,
      'DYNAMIC_TYPE_SUBSCRIPTION_NEW' => major?.liveSubscription,
      _ => null,
    };
  }

  String? get queueVideoId => switch (type) {
    'DYNAMIC_TYPE_AV' || 'DYNAMIC_TYPE_UGC_SEASON' => attachedVideo?.bvid,
    _ => null,
  };

  PostCover? get postCover {
    final video = attachedVideo;
    final stream = broadcast;
    final live = type == 'DYNAMIC_TYPE_LIVE'
        ? modules.moduleDynamic?.major?.live
        : null;
    final url = video?.cover ?? stream?.cover ?? live?.cover;
    if (url == null || url.isEmpty) return null;
    return (
      title: video?.title ?? stream?.title ?? live?.title,
      url: url,
      bvid: queueVideoId,
    );
  }
}
