import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/match.dart';
import 'package:pilinarafuture/models_new/match/match_info/contest.dart';
import 'package:pilinarafuture/pages/common/dyn/common_dyn_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class MatchInfoController extends CommonDynController {
  @override
  final int oid;
  MatchInfoController(String id) : oid = int.parse(id);
  @override
  final int replyType = 27;

  @override
  dynamic get sourceId => oid.toString();

  final Signal<LoadingState<MatchContest?>> infoState = signal(
    LoadingState<MatchContest?>.loading(),
  );

  @override
  void initialize() {
    super.initialize();
    getMatchInfo();
  }

  Future<void> getMatchInfo() async {
    final res = await MatchHttp.matchInfo(oid);
    if (res.isSuccess) {
      queryData();
    }
    infoState.value = res;
  }
}
