import 'package:pilinarafuture/models_new/space/space_article/item.dart';

class SpaceArticleData {
  int? count;
  List<SpaceArticleItem>? item;
  int? listsCount;

  SpaceArticleData.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      item = (json['item'] as List<dynamic>?)
          ?.map((e) => SpaceArticleItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      listsCount = json['lists_count'] as int?;
}
