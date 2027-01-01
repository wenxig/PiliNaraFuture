import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space/list.dart';
import 'package:pilinarafuture/models_new/space/space_article/item.dart';

class Article {
  int? count;
  List<SpaceArticleItem>? item;
  int? listsCount;
  List<ListItem>? lists;

  Article.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      item = json.objects('item', SpaceArticleItem.fromJson),
      listsCount = json['lists_count'] as int?,
      lists = json.objects('lists', ListItem.fromJson);
}
