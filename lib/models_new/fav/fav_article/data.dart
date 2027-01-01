import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/fav/fav_article/item.dart';

class FavArticleData {
  List<FavArticleItemModel>? items;
  bool? hasMore;

  FavArticleData.fromJson(Map<String, dynamic> json)
    : items = json.objects('items', FavArticleItemModel.fromJson),
      hasMore = json['has_more'] as bool?;
}
