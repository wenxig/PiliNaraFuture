import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models_new/search/search_trending/data.dart';
import 'package:pilinarafuture/models_new/search/search_trending/list.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

class SearchTrendingController
    extends ListPageModel<SearchTrendingData, SearchTrendingItemModel> {
  int topCount = 0;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<SearchTrendingItemModel>? getDataList(SearchTrendingData response) {
    topCount = response.topCount;
    return response.list;
  }

  @override
  Future<LoadingState<SearchTrendingData>> customGetData() =>
      SearchHttp.searchTrending(needsTop: true, cancelToken: pageRead.token);
}
