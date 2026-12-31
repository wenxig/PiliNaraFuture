import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/models_new/upower_rank/data.dart';
import 'package:pilinarafuture/models_new/upower_rank/level_info.dart';
import 'package:pilinarafuture/models_new/upower_rank/rank_info.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class UpowerRankController
    extends ListPageModel<UpowerRankData, UpowerRankInfo> {
  UpowerRankController({
    this.privilegeType,
    required this.upMid,
  });

  final String upMid;
  final int? privilegeType;

  late final Signal<List<LevelInfo>?> tabs = Signal<List<LevelInfo>?>(null);

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<UpowerRankInfo>? getDataList(UpowerRankData response) {
    isEnd = true;
    if (privilegeType == null &&
        response.levelInfo != null &&
        response.levelInfo!.length > 1) {
      tabs.value = response.levelInfo;
    }
    return response.rankInfo;
  }

  @override
  Future<LoadingState<UpowerRankData>> customGetData() => MemberHttp.upowerRank(
    upMid: upMid,
    page: page,
    privilegeType: privilegeType,
  );
}
