import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/article/article_list/article.dart';
import 'package:pilinarafuture/models_new/article/article_list/data.dart';
import 'package:pilinarafuture/models_new/article/article_list/list.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class ArticleListController
    extends ListPageModel<ArticleListData, ArticleListItemModel> {
  final String id;
  ArticleListController(this.id);

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  final list = Signal<ArticleListInfo?>(null);
  Owner? author;

  @override
  List<ArticleListItemModel>? getDataList(ArticleListData response) {
    list.value = response.list;
    author = response.author;
    return response.articles;
  }

  @override
  Future<LoadingState<ArticleListData>> customGetData() =>
      DynamicsHttp.articleList(id: id);
}
