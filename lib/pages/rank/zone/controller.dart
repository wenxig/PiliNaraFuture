import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/discovery/data/feed.dart';
import 'package:pilinarafuture/features/discovery/domain/pages.dart';
import 'package:pilinarafuture/features/discovery/presentation/session.dart';
import 'package:pilinarafuture/models/common/rank_type.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class ZoneController extends ListPageModel<List<RankEntry>?, RankEntry>
    with RecommendationSession {
  ZoneController(this.rank);
  final RankType rank;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<LoadingState<List<RankEntry>?>> customGetData() {
    final token = pageRead.token;
    if (rank.rid case final id?) return DiscoveryFeed.ranking(id, token);
    final type = rank.seasonType!;
    return type == 1
        ? DiscoveryFeed.pgcRankList(seasonType: type, token: token)
        : DiscoveryFeed.pgcSeasonRankList(seasonType: type, token: token);
  }
}
