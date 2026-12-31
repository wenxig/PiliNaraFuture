import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/models/common/live/live_contribution_rank_type.dart';
import 'package:pilinarafuture/models_new/live/live_contribution_rank/data.dart';
import 'package:pilinarafuture/models_new/live/live_contribution_rank/item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class ContributionRankController
    extends ListPageModel<LiveContributionRankData, LiveContributionRankItem> {
  final Object ruid;
  final Object roomId;
  final LiveContributionRankType type;

  ContributionRankController({
    required this.ruid,
    required this.roomId,
    required this.type,
  });

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<LiveContributionRankItem>? getDataList(
    LiveContributionRankData response,
  ) {
    return response.item;
  }

  @override
  Future<LoadingState<LiveContributionRankData>> customGetData() =>
      LiveHttp.liveContributionRank(
        ruid: ruid,
        roomId: roomId,
        page: page,
        type: type,
      );
}
