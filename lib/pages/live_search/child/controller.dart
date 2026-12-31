import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/models/common/live/live_search_type.dart';
import 'package:pilinarafuture/models_new/live/live_search/data.dart';

class LiveSearchChildController extends SearchResults<LiveSearchData, dynamic> {
  LiveSearchChildController(this.searchType);

  final LiveSearchType searchType;

  @override
  List? getDataList(LiveSearchData response) {
    switch (searchType) {
      case LiveSearchType.room:
        total.value = response.room?.totalRoom ?? 0;
        return response.room?.list;
      case LiveSearchType.user:
        total.value = response.user?.totalUser ?? 0;
        return response.user?.list;
    }
  }

  @override
  Future<LoadingState<LiveSearchData>> customGetData() {
    return LiveHttp.liveSearch(
      page: page,
      keyword: keyword,
      type: searchType,
    );
  }
}
