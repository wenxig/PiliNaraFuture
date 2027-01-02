import 'package:collection/collection.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

typedef ResolvedEpisode = ({
  PgcInfoModel info,
  EpisodeItem item,
  int season,
  int id,
  int cid,
  int aid,
  String bvid,
  int? section,
});

/// App links and card taps share lookup and validation. A restored address
/// requires the exact episode. Opening a season may resume or use its first item.
final class EpisodeRequest {
  const EpisodeRequest({
    this.seasonId,
    this.epId,
    this.aid,
    this.course = false,
  });
  final Object? seasonId;
  final int? epId;
  final int? aid;
  final bool course;
  static final _pattern = RegExp(r'(ep|ss)(\d+)');

  static EpisodeRequest? parse(String url, {bool course = false, int? aid}) {
    final match = _pattern.firstMatch(url);
    if (match == null) return null;
    final season = match[1] == 'ss';
    final value = match[2]!;
    final number = int.tryParse(value);
    if (number == null) return null;
    return EpisodeRequest(
      seasonId: season ? value : null,
      epId: season ? null : number,
      course: course,
      aid: aid,
    );
  }

  Future<LoadingState<ResolvedEpisode>> load({bool restoring = false}) async {
    final session = activeAccounts.main;
    final video = activeAccounts.video;
    final fetch = course ? SearchHttp.pugvInfo : SearchHttp.pgcInfo;
    final result = await fetch(seasonId: seasonId, epId: epId);
    if (!identical(session, activeAccounts.main) ||
        !identical(video, activeAccounts.video)) {
      return const Failure(null, kind: FailureKind.cancelled);
    }
    if (result case Failure reason) return reason;
    final target = resolve(result.data, restoring: restoring);
    return target == null
        ? const Failure(null, kind: FailureKind.unavailable)
        : Success(target);
  }

  ResolvedEpisode? resolve(PgcInfoModel info, {bool restoring = false}) {
    final int? season = info.seasonId;
    if (season == null) return null;
    EpisodeItem? item;
    int? section;
    if (!course) {
      (item, section) = info.findEpisode(epId);
    } else {
      final list = info.episodes;
      if (list == null || list.isEmpty) return null;
      final wanted =
          epId ?? (restoring ? null : info.userStatus?.progress?.lastEpId);
      item =
          list.firstWhereOrNull(
            (e) =>
                aid != null ? e.aid == aid : wanted != null && e.id == wanted,
          ) ??
          list.first;
    }
    final cid = item?.cid;
    if (item == null || cid == null) return null;
    final id = course ? item.id : item.epId;
    if (id == null || (restoring && epId != null && epId != id)) return null;
    final int videoId;
    final String bvid;
    if (course) {
      if (item.aid case final a?) {
        videoId = a;
        bvid = IdUtils.av2bv(a);
      } else {
        return null;
      }
    } else {
      final source = item.bvid;
      final parsed = IdUtils.tryBv2av(source);
      if (parsed == null) return null;
      bvid = source!;
      videoId = parsed;
    }
    return (
      info: info,
      item: item,
      season: season,
      id: id,
      cid: cid,
      aid: videoId,
      bvid: bvid,
      section: section,
    );
  }
}
