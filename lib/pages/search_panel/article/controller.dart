import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/search/domain/query.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/search/article_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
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

  void onShowFilterDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final theme = Theme.of(context);
          return SingleChildScrollView(
            padding: EdgeInsets.only(
              top: 20,
              left: 16,
              right: 16,
              bottom: 100 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Text(
                  tr('pages.search_panel.article.controller.text_a96c9a85'),
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ArticleOrderType.values.map((e) {
                    final isCurr =
                        e ==
                        (articleOrderType.value ?? ArticleOrderType.totalrank);
                    return SearchText(
                      text: e.label,
                      onTap: (_) {
                        articleOrderType.value = e;
                        if (finishRoute(context)) onSortSearch(label: e.label);
                      },
                      bgColor: isCurr
                          ? theme.colorScheme.secondaryContainer
                          : null,
                      textColor: isCurr
                          ? theme.colorScheme.onSecondaryContainer
                          : null,
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                Text(
                  tr('pages.search_panel.article.controller.text_5d6f637d'),
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ArticleZoneType.values.map((e) {
                    final isCurr = e == articleZoneType.value;
                    return SearchText(
                      text: e.label,
                      onTap: (_) {
                        articleZoneType.value = e;
                        if (finishRoute(context)) onSortSearch(label: e.label);
                      },
                      bgColor: isCurr
                          ? theme.colorScheme.secondaryContainer
                          : null,
                      textColor: isCurr
                          ? theme.colorScheme.onSecondaryContainer
                          : null,
                    );
                  }).toList(),
                ),
                buildKeywordFilterSection(context, theme, setState),
              ],
            ),
          );
        },
      ),
    );
  }
}
