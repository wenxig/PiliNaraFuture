import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/data/episode.dart';
import 'package:pilinarafuture/features/video/presentation/resolve_part.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:pilinarafuture/utils/shorts_gate.dart';
import 'package:pilinarafuture/utils/utils.dart';

void reportVideo(int aid) {
  nav.open<void>(
    RouteId.webview,
    parameters: {'url': 'https://www.bilibili.com/appeal/?avid=$aid'},
  );
}

Future<void> openFirstVideoPart(
  String bvid, {
  int? aid,
  String? cover,
  String? title,
}) async {
  final part = await resolveVideoPart(bvid: bvid);
  if (part?.cid case final cid?) {
    openVideo(
      aid: aid,
      bvid: bvid,
      cid: cid,
      cover: cover,
      dimension: part!.dimension,
      title: title,
    );
  }
}

Future<void>? openVideo({
  VideoType videoType = VideoType.ugc,
  int? aid,
  String? bvid,
  required int cid,
  int? seasonId,
  int? epId,
  int? pgcType,
  String? cover,
  String? coverTag,
  String? title,
  int? progress, // milliseconds
  Map<Object?, Object?>? extraArguments,
  bool off = false,
  bool isVertical = false,
  Dimension? dimension,
  Int64? rootRpId,
  Int64? secondRpId,
}) {
  final tappedCover = VideoCardFlight.takeTag();
  // 自动进入 Shorts 由播放器设置控制，视频宽高不参与判断。
  if (!off &&
      progress == null &&
      rootRpId == null &&
      secondRpId == null &&
      extraArguments == null &&
      videoType == VideoType.ugc &&
      ShortsGate.autoEnabled) {
    final String? targetBvid =
        bvid ?? (aid == null ? null : IdUtils.av2bv(aid));
    if (targetBvid != null) {
      return nav.open<void>(
        RouteId.shorts,
        parameters: {'bvid': targetBvid},
        arguments: {
          'title': title,
          'cover': cover,
          'coverTag': ?(coverTag ?? tappedCover),
        },
        preventDuplicates: false,
      );
    }
  }
  final arguments = {
    'aid': aid ?? IdUtils.bv2av(bvid!),
    'bvid': bvid ?? IdUtils.av2bv(aid!),
    'cid': cid,
    'seasonId': ?seasonId,
    'epId': ?epId,
    'pgcType': ?pgcType,
    'cover': ?cover,
    'coverTag': ?(coverTag ?? tappedCover),
    'title': ?title,
    'progress': ?progress,
    'videoType': videoType,
    'isVertical': dimension?.isVertical ?? isVertical,
    'heroTag': Utils.makeHeroTag(cid),
    rootRpIdKey: ?rootRpId,
    secondRpIdKey: ?secondRpId,
    ...?extraArguments,
  };
  return nav.openAnother(RouteId.videoV, arguments: arguments, off: off);
}

bool openSeriesLink(
  String uri, {
  bool isPgc = true,
  int? progress,
  int? aid,
  bool off = false,
  bool viewLater = false,
}) {
  final request = EpisodeRequest.parse(uri, course: !isPgc, aid: aid);
  if (request == null) return false;
  _showEpisode(request, progress: progress, off: off, viewLater: viewLater);
  return true;
}

Future<void> openSeries({
  Object? seasonId,
  int? epId,
  int? aid,
  bool course = false,
  int? progress,
  bool off = false,
  bool viewLater = false,
}) => _showEpisode(
  EpisodeRequest(seasonId: seasonId, epId: epId, aid: aid, course: course),
  progress: progress,
  off: off,
  viewLater: viewLater,
);

Future<void> _showEpisode(
  EpisodeRequest request, {
  required int? progress,
  required bool off,
  required bool viewLater,
}) async {
  SmartDialog.showLoading<void>(msg: tr('links.fetching'));
  final LoadingState<ResolvedEpisode> result;
  try {
    result = await request.load();
  } catch (_) {
    SmartDialog.showToast(tr('utils.page_utils.showtoast_57533634'));
    return;
  } finally {
    SmartDialog.dismiss<void>();
  }
  if (result case Failure(:final kind)) {
    if (kind == FailureKind.unavailable) {
      SmartDialog.showToast(
        tr(
          request.course
              ? 'utils.page_utils.showtoast_57533634'
              : 'utils.page_utils.showtoast_e40fcb16',
        ),
      );
    } else if (kind != FailureKind.cancelled) {
      result.toast();
    }
    return;
  }
  final target = result.data;
  openVideo(
    videoType: request.course ? .pugv : .pgc,
    aid: target.aid,
    bvid: target.bvid,
    cid: target.cid,
    seasonId: target.season,
    epId: target.id,
    cover: target.item.cover,
    title: request.course ? null : target.item.title,
    progress: progress,
    extraArguments: {
      'pgcItem': target.info,
      if (viewLater) 'viewLater': true,
      'sectionIndex': ?target.section,
    },
    off: off,
  );
}
