import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class ZoneController extends ListPageModel {
  ZoneController({this.rid, this.seasonType});

  final int? rid;
  final int? seasonType;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<LoadingState> customGetData() {
    if (rid != null) {
      return VideoHttp.getRankVideoList(rid!);
    }
    if (seasonType == 1) {
      return VideoHttp.pgcRankList(seasonType: seasonType!);
    }
    return VideoHttp.pgcSeasonRankList(seasonType: seasonType!);
  }
}
