import 'package:pilinarafuture/models_new/fav/fav_article/item.dart';

class FavArticleData {
  List<FavArticleItemModel>? items;
  bool? hasMore;

  FavArticleData.fromJson(Map<String, dynamic> json)
    : items = (json['items'] as List<dynamic>?)
          ?.map((e) => FavArticleItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      hasMore = json['has_more'] as bool?;
}
