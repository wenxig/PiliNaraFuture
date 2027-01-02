import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/models/common/member/archive_sort_type_app.dart';
import 'package:pilinarafuture/models/common/member/web_ss_type.dart';
import 'package:pilinarafuture/models_new/member/season_web/archive.dart';
import 'package:pilinarafuture/models_new/member/season_web/data.dart';
import 'package:pilinarafuture/pages/member_video_web/base/controller.dart';
import 'package:pilinarafuture/routes/_session/ss-web/input.dart';
import 'package:pilinarafuture/state/signals.dart';

class MemberSSWebCtr
    extends BaseVideoWebCtr<SeasonWebData, SeasonArchive, ArchiveSortTypeApp> {
  @override
  final Signal<ArchiveSortTypeApp> order = Signal(.desc);
  MemberSSWebCtr(ArchiveSeries input)
    : _type = input.type,
      _id = input.id,
      super(input.mid);
  final WebSsType _type;
  final Object _id;

  @override
  List<SeasonArchive>? getDataList(SeasonWebData response) {
    return response.archives;
  }

  @override
  bool customHandleResponse(
    bool isRefresh,
    Success<SeasonWebData> response,
  ) {
    if (isRefresh) {
      final data = response.response;
      if (data.page?.total case final total?) {
        count = total;
        totalPage = (total / ps).ceil();
      }
    }
    return false;
  }

  @override
  Future<LoadingState<SeasonWebData>> customGetData() =>
      MemberHttp.seasonSeriesWeb(
        type: _type,
        mid: mid,
        id: _id,
        ps: ps,
        pn: page,
        sort: order.value,
      );
}
