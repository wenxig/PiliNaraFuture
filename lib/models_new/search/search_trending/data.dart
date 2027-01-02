import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/search/search_rcmd/data.dart';
import 'package:pilinarafuture/models_new/search/search_trending/list.dart';

class SearchTrendingData extends SearchRcmdData {
  late int topCount;

  SearchTrendingData.fromJson(
    Map<String, dynamic> json, {
    bool needsTop = false,
  }) {
    list = json.objects('list', SearchTrendingItemModel.fromJson);
    if (needsTop) {
      final topList = json.objects(
        'top_list',
        SearchTrendingItemModel.fromJson,
      );
      topCount = topList?.length ?? 0;
      if (topList != null && topList.isNotEmpty) {
        if (list != null) {
          list!.insertAll(0, topList);
        } else {
          list = topList;
        }
      }
    }
  }
}
