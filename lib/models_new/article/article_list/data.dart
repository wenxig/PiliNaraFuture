import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/article/article_list/article.dart';
import 'package:pilinarafuture/models_new/article/article_list/list.dart';

class ArticleListData {
  ArticleListInfo? list;
  List<ArticleListItemModel>? articles;
  Owner? author;

  ArticleListData.fromJson(Map<String, dynamic> json)
    : list = json.object('list', ArticleListInfo.fromJson),
      articles = json.objects('articles', ArticleListItemModel.fromJson),
      author = json.object('author', Owner.fromJson);
}
