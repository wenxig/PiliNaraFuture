import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/search/search_trending/list.dart';

class SearchRcmdData {
  List<SearchTrendingItemModel>? list;

  SearchRcmdData({this.list});

  factory SearchRcmdData.fromJson(Map<String, dynamic> json) => SearchRcmdData(
    list: json.objects('list', SearchTrendingItemModel.fromJson),
  );
}
