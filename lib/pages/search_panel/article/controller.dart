import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/features/search/domain/query.dart';
import 'package:pilinarafuture/models/common/search/article_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/recommend_filter.dart';

class SearchArticleController
    extends SearchPanelController<SearchArticleData, SearchArticleItemModel> {
  SearchArticleController({
    required super.session,
    required super.searchType,
  });

  @override
  void initialize() {
    super.initialize();
    jump2Article();
  }

  void jump2Article() {
    String? cvid = RegExp(
      r'^cv(id)?(\d+)$',
      caseSensitive: false,
    ).matchAsPrefix(keyword)?.group(2);
    if (cvid != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (disposed) return;
        nav.open(RouteId.articlePage, parameters: {'id': cvid, 'type': 'read'});
      });
    }
  }

  final articleOrderType = signal<ArticleOrderType?>(null);
  final articleZoneType = signal(ArticleZoneType.all);
  @override
  ArticleOptions get options =>
      ArticleOptions(articleOrderType.peek(), articleZoneType.peek());

  @override
  List<SearchArticleItemModel>? getDataList(SearchArticleData response) =>
      response.list
          ?.where(
            (item) => !RecommendFilter.searchShouldRemove(
              item.mid,
              item.title.map((e) => e.text).join(),
            ),
          )
          .toList();
}
