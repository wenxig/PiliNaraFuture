import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/presentation/session.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/presentation/pagination.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/router/history_scroll.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

typedef SearchPanelFactory<M> = M Function({
  required SearchResultController session,
  required SearchType searchType,
});

abstract class CommonSearchPanel<M extends ViewModel> extends StatefulWidget {
  const CommonSearchPanel({
    super.key,
    required this.session,
    required this.searchType,
    required this.create,
  });
  final SearchResultController session;
  final SearchType searchType;
  final SearchPanelFactory<M> create;
}

abstract class CommonSearchPanelState<
  S extends CommonSearchPanel<M>,
  R extends SearchNumData<T>,
  T,
  M extends SearchPanelController<R, T>
>
    extends State<S>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  late final M controller;

  @override
  void initState() {
    super.initState();
    controller = own(
      widget.create(session: widget.session, searchType: widget.searchType),
    );
  }

  late final _tail = PageTail(
    controller,
    enabled: () => mounted && !controller.requiresManual,
  );

  @protected
  void requestNextPage() => _tail.schedule();

  late ColorScheme colorScheme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final list = AppRefresh(
      onRefresh: controller.onRefresh,
      child: CustomScrollView(
        controller: controller.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          ?buildHeader(),
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: LoadView.sliver(
              source: controller.loadingState,
              builder: (_, state) => _buildBody(state),
            ),
          ),
        ],
      ),
    );
    return SignalBuilder(
      builder: (_) => HistoryScroll(
        controller: controller.scrollController,
        ready: controller.loadingState.value is Success,
        tab: widget.searchType.name,
        loadMore: () async {
          if (controller.isEnd || controller.isLoading) return false;
          final before = controller.page;
          await controller.onLoadMore();
          return controller.page > before;
        },
        child: list,
      ),
    );
  }

  Widget get buildLoading;

  Widget _buildBody(LoadingState<List<T>?> loadingState) {
    return switch (loadingState) {
      Loading() => buildLoading,
      Success(:final response) => buildSuccess(response),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }

  @protected
  Widget buildSuccess(List<T>? response) {
    if (response == null || response.isEmpty) {
      if (controller.hadFilteredPage) return _buildFilteredOut();
      return HttpError(onReload: controller.onReload);
    }
    return buildResults(
      controller.filterKeywords(response, getTitle, getTags: getTags),
    );
  }

  @protected
  Widget buildResults(List<T> list, {List<Widget> leading = const []}) {
    if (list.isEmpty && leading.isEmpty) return _buildFilteredOut();
    final showLoadMore =
        !controller.isEnd &&
        (controller.requiresManual || controller.hasKeywordFilter);
    if (leading.isEmpty && !showLoadMore) return buildList(list);
    return SliverMainAxisGroup(
      slivers: [
        ...leading,
        if (list.isNotEmpty) buildList(list),
        if (showLoadMore) _buildInlineLoadMore(),
      ],
    );
  }

  Widget _moreButton() => SignalBuilder(
    builder: (_) => PaginationButton(
      busy: controller.loadingNext.value,
      retry: controller.needsRetry,
      onPressed: controller.loadMoreManually,
    ),
  );

  Widget _buildFilteredOut() {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.filter_list_off, size: 48, color: colorScheme.outline),
              const SizedBox(height: 12),
              Text(
                controller.hadFilteredPage
                    ? tr('search.rulesHidden')
                    : tr('pages.search_panel.view.text_8bbfd8a1'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                controller.isEnd
                    ? controller.hadFilteredPage
                          ? tr('search.rulesEnd')
                          : tr('pages.search_panel.view.text_926d1844')
                    : tr('pages.search_panel.view.text_c44b46f3'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: colorScheme.outline),
              ),
              if (!controller.isEnd) ...[
                const SizedBox(height: 16),
                _moreButton(),
                const SizedBox(height: 8),
                Text(
                  tr('pages.search_panel.view.text_a7b63721'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: colorScheme.outline),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget? buildHeader() => null;

  Widget _buildInlineLoadMore() {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(child: _moreButton()),
      ),
    );
  }

  String? getTitle(T item) => null;

  Iterable<String>? getTags(T item) => null;

  Widget buildList(List<T> list);
}
