import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/sliver/sliver_floating_header.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/search/article_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/search_panel/article/controller.dart';
import 'package:pilinarafuture/pages/search_panel/article/widgets/item.dart';
import 'package:pilinarafuture/pages/search_panel/filters.dart';
import 'package:pilinarafuture/pages/search_panel/view.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';

class SearchArticlePanel extends CommonSearchPanel<SearchArticleController> {
  const SearchArticlePanel({
    super.key,
    required super.session,
    super.create = SearchArticleController.new,
    required super.searchType,
  });

  @override
  State<SearchArticlePanel> createState() => _SearchArticlePanelState();
}

class _SearchArticlePanelState
    extends
        CommonSearchPanelState<
          SearchArticlePanel,
          SearchArticleData,
          SearchArticleItemModel,
          SearchArticleController
        >
    with GridMixin {
  @override
  String? getTitle(SearchArticleItemModel item) =>
      item.subTitle ?? item.title.map((e) => e.text).join();

  @override
  Widget buildHeader() {
    return SliverFloatingHeaderWidget(
      backgroundColor: colorScheme.surface,
      child: Padding(
        padding: const .fromLTRB(25, 0, 12, 4),
        child: Row(
          children: [
            SignalBuilder(
              builder: (_) => Text(
                tr('pages.search_panel.article.view.text_82bb152f', [
                  (controller.articleOrderType.value ??
                          ArticleOrderType.totalrank)
                      .label,
                ]),
                maxLines: 1,
                style: TextStyle(color: colorScheme.outline),
              ),
            ),
            const Spacer(),
            SignalBuilder(
              builder: (_) => Text(
                tr('pages.search_panel.article.view.text_0b4d4ff4', [
                  controller.articleZoneType.value.label,
                ]),
                maxLines: 1,
                style: TextStyle(color: colorScheme.outline),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: 32,
              height: 32,
              child: IconButton(
                tooltip: tr('pages.search_panel.article.view.tooltip_b5f15473'),
                style: const ButtonStyle(
                  padding: WidgetStatePropertyAll(EdgeInsets.zero),
                ),
                onPressed: () => showSearchFilters(context, controller),
                icon: SignalBuilder(
                  builder: (_) => Icon(
                    controller.hasKeywordFilter
                        ? Icons.filter_list
                        : Icons.filter_list_off,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildList(List<SearchArticleItemModel> list) {
    return SliverGrid.builder(
      gridDelegate: gridDelegate,
      itemBuilder: (context, index) {
        if (index == list.length - 1) {
          requestNextPage();
        }
        return SearchArticleItem(item: list[index]);
      },
      itemCount: list.length,
    );
  }

  @override
  Widget get buildLoading => gridSkeleton;
}
