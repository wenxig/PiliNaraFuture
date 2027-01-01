import 'dart:math' show min;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/video/domain/directory.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode_base.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/video/download_panel/view.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/platform/environment.dart';

Future<void> openVideoDownload(
  BuildContext context,
  CommonIntroController intro,
) async {
  final video = intro.videoDetailCtr;
  if (intro.disposed || video.disposed) return;
  final revision = video.sourceRevision;
  final cid = video.cid.peek();
  final queue = video.offline.queue;
  await queue.waitForInitialization;
  if (!context.mounted ||
      intro.disposed ||
      video.disposed ||
      video.sourceRevision != revision ||
      video.cid.peek() != cid) {
    return;
  }

  final parts = intro is UgcIntroController ? intro : null;
  final series = intro is PgcIntroController ? intro : null;
  final videoDetail = parts?.videoDetail.peek();
  final pgcItem = series?.pgcItem;
  final episodes = videoDetail != null
      ? EpisodeDirectory.downloads(videoDetail)
      : List<BaseEpisodeItem>.unmodifiable(
          pgcItem?.episodes?.isNotEmpty == true
              ? pgcItem!.episodes!
              : series?.episodes ?? const [],
        );
  if (episodes.isEmpty) return;
  final targetCid = videoDetail?.hasSeason == true
      ? parts?.seasonCid ?? cid
      : cid;
  final index = episodes.indexWhere((e) => e.cid == targetCid);
  final cidSet = queue.downloadList
      .followedBy(queue.waitDownloadQueue)
      .map((e) => e.cid)
      .toSet();
  showAppSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
    ),
    builder: (context) {
      final maxChildSize =
          PlatformUtils.isMobile &&
              !(MediaQuery.orientationOf(context) == Orientation.portrait)
          ? 1.0
          : 0.7;
      return DraggableScrollableSheet(
        snap: true,
        expand: false,
        minChildSize: 0,
        snapSizes: [maxChildSize],
        maxChildSize: maxChildSize,
        initialChildSize: maxChildSize,
        builder: (context, scrollController) => DownloadPanel(
          index: index,
          videoDetail: videoDetail,
          pgcItem: pgcItem,
          episodes: episodes,
          scrollController: scrollController,
          ugcIntroController: parts,
          cidSet: cidSet,
        ),
      );
    },
  );
}
