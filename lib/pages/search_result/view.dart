import 'package:pilinarafuture/router/location.dart';
import 'package:pilinarafuture/routes/search/results/params.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/pages/search/controller.dart';
import 'package:pilinarafuture/pages/search_panel/all/view.dart';
import 'package:pilinarafuture/pages/search_panel/article/view.dart';
import 'package:pilinarafuture/pages/search_panel/live/view.dart';
import 'package:pilinarafuture/pages/search_panel/pgc/view.dart';
import 'package:pilinarafuture/pages/search_panel/user/view.dart';
import 'package:pilinarafuture/pages/search_panel/video/view.dart';
import 'package:pilinarafuture/pages/search_result/controller.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class SearchResultPage extends StatefulWidget {
  const SearchResultPage({
    super.key,
    required this.keyword,
    required this.initialIndex,
    this.sourceTag,
  });
  final String keyword;
  final int initialIndex;
  final String? sourceTag;

  @override
  State<SearchResultPage> createState() => _SearchResultPageState();
}

class _SearchResultPageState extends State<SearchResultPage>
    with SingleTickerProviderStateMixin {
  late SearchResultController _searchResultController;
  late TabController _tabController;
  final String _tag = DateTime.now().millisecondsSinceEpoch.toString();
  bool get _isFromSearch => widget.sourceTag != null;
  SSearchController? sSearchController;

  @override
  void initState() {
    super.initState();
    _searchResultController = Get.put(
      SearchResultController(widget.keyword),
      tag: _tag,
    );

    _tabController = TabController(
      vsync: this,
      initialIndex: widget.initialIndex.clamp(0, SearchType.actives.length - 1),
      length: SearchType.actives.length,
    );

    _tabController.addListener(listener);
    if (_isFromSearch) {
      try {
        sSearchController = Get.find<SSearchController>(
          tag: widget.sourceTag,
        );
      } catch (_) {}
    }
  }

  void listener() {
    final index = _tabController.index;
    sSearchController?.initIndex = index;
    nav.updateAddress(
      ModalRoute.of(context)?.settings,
      locationOf(searchResults(widget.keyword, tab: index).input)!,
    );
  }

  @override
  void dispose() {
    _tabController
      ..removeListener(listener)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        shape: Border(
          bottom: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.08),
            width: 1,
          ),
        ),
        title: GestureDetector(
          onTap: () {
            if (_isFromSearch) {
              Get.back(result: true);
            } else {
              nav.open(
                RouteId.search,
                off: true,
                parameters: {'text': _searchResultController.keyword},
              );
            }
          },
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: double.infinity,
            child: Text(
              _searchResultController.keyword,
              style: theme.textTheme.titleMedium,
              maxLines: 1,
            ),
          ),
        ),
      ),
      body: ViewSafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TabBar(
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              splashFactory: NoSplash.splashFactory,
              padding: const EdgeInsets.only(top: 4, left: 8, right: 8),
              controller: _tabController,
              tabs: SearchType.actives
                  .map(
                    (item) => Obx(
                      () {
                        int count = _searchResultController.count[item.index];
                        return Tab(
                          text:
                              '${item.label}${count != -1 ? ' ${count > 99 ? '99+' : count}' : ''}',
                        );
                      },
                    ),
                  )
                  .toList(),
              isScrollable: true,
              indicatorWeight: 0,
              indicatorPadding: const EdgeInsets.symmetric(
                horizontal: 3,
                vertical: 8,
              ),
              indicator: BoxDecoration(
                color: theme.colorScheme.secondaryContainer,
                borderRadius: const BorderRadius.all(Radius.circular(20)),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: theme.colorScheme.onSecondaryContainer,
              labelStyle:
                  TabBarTheme.of(
                    context,
                  ).labelStyle?.copyWith(fontSize: 13) ??
                  const TextStyle(fontSize: 13),
              dividerColor: Colors.transparent,
              dividerHeight: 0,
              unselectedLabelColor: theme.colorScheme.outline,
              tabAlignment: TabAlignment.start,
              onTap: (index) {
                if (!_tabController.indexIsChanging) {
                  if (_searchResultController.toTopIndex.value == index) {
                    _searchResultController.toTopIndex.refresh();
                  } else {
                    _searchResultController.toTopIndex.value = index;
                  }
                }
              },
            ),
            Expanded(
              child: RouteAccent(
                child: tabBarView(
                  controller: _tabController,
                  children: SearchType.actives
                      .map(
                        (item) => switch (item) {
                          .all => SearchAllPanel(
                            tag: _tag,
                            searchType: item,
                            keyword: _searchResultController.keyword,
                          ),
                          .video => SearchVideoPanel(
                            tag: _tag,
                            searchType: item,
                            keyword: _searchResultController.keyword,
                          ),
                          .media_bangumi ||
                          .media_ft ||
                          .taiwanBangumi ||
                          .hongKongBangumi => SearchPgcPanel(
                            tag: _tag,
                            searchType: item,
                            keyword: _searchResultController.keyword,
                          ),
                          .live_room => SearchLivePanel(
                            tag: _tag,
                            searchType: item,
                            keyword: _searchResultController.keyword,
                          ),
                          .bili_user => SearchUserPanel(
                            tag: _tag,
                            searchType: item,
                            keyword: _searchResultController.keyword,
                          ),
                          .article => SearchArticlePanel(
                            tag: _tag,
                            searchType: item,
                            keyword: _searchResultController.keyword,
                          ),
                        },
                      )
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
