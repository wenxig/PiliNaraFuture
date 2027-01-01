import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/data/episode.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

typedef SeriesLookup = Future<LoadingState<PgcInfoModel>> Function(int season);
typedef PartLookup = Future<int?> Function(int aid, String bvid);

/// An episode address and its season are committed together, only after all
/// required identifiers are available. Choosing a different episode also
/// supersedes an in-flight season lookup.
final class SeriesSelection {
  SeriesSelection({
    required this.owner,
    required this.resolve,
    required this.commit,
    required this.failed,
  });
  final Object? Function() owner;
  final PartLookup resolve;
  final void Function(ResolvedEpisode target, {required bool manual}) commit;
  final void Function(Failure error) failed;
  final _intent = LatestIntent();

  bool Function() _start() {
    final expected = owner();
    final selected = _intent.begin();
    return () => expected != null && selected() && owner() == expected;
  }

  Future<bool> season(int id, SeriesLookup query) async {
    final current = _start();
    if (!current()) return false;
    final result = await query(id);
    if (!current()) return false;
    if (result case Failure error) {
      failed(error);
      return false;
    }
    final value = result.dataOrNull;
    if (value == null || value.seasonId != id) return _invalid();
    final (item, section) = value.findEpisode();
    if (item == null) return _invalid();
    return _open(current, value, item, section: section, manual: true);
  }

  Future<bool> episode(
    PgcInfoModel info,
    EpisodeItem item, {
    required int? section,
    required bool manual,
  }) => _open(_start(), info, item, section: section, manual: manual);

  bool _invalid() {
    failed(const Failure(null, kind: FailureKind.unavailable));
    return false;
  }

  Future<bool> _open(
    bool Function() current,
    PgcInfoModel info,
    EpisodeItem item, {
    required int? section,
    required bool manual,
  }) async {
    if (!current()) return false;
    final season = info.seasonId;
    final id = item.epId ?? item.id;
    final aid = item.aid ?? IdUtils.tryBv2av(item.bvid);
    if (season == null || id == null || aid == null || aid <= 0) {
      return _invalid();
    }
    final bvid = item.bvid?.isNotEmpty == true
        ? item.bvid!
        : IdUtils.av2bv(aid);
    final cid = item.cid ?? await resolve(aid, bvid);
    if (!current() || cid == null) return false;
    if (cid <= 0) return _invalid();
    commit((
      info: info,
      item: item,
      season: season,
      id: id,
      cid: cid,
      aid: aid,
      bvid: bvid,
      section: section,
    ), manual: manual);
    return true;
  }
}
