import 'dart:async';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/page_pacing.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/search/domain/filter.dart';
import 'package:pilinarafuture/features/search/domain/query.dart';
import 'package:pilinarafuture/features/search/presentation/session.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

/// Search filters do not need to own the type of the tab's result rows.
typedef SearchFiltersController =
    SearchPanelController<SearchNumData<Object?>, Object?>;

class SearchPanelController<R extends SearchNumData<T>, T>
    extends ListPageModel<R, T> {
  SearchPanelController({
    required this.session,
    required this.searchType,
  });
  final SearchResultController session;
  String get keyword => session.keyword;
  final SearchType searchType;
  SearchOptions? get options => null;
  bool _initialRequest = true;

  @override
  bool get hasFooter => true;

  // client-side keyword filter
  final ListSignal<String> includeKeywords = ListSignal(<String>[]);
  final ListSignal<String> excludeKeywords = ListSignal(<String>[]);

  bool get supportsVideoTagFilter =>
      searchType == SearchType.all || searchType == SearchType.video;

  late final _filter = computed(
    () => SearchFilter(includeKeywords.value, excludeKeywords.value),
  );

  List<E> filterKeywords<E>(
    List<E> list,
    String? Function(E) getTitle, {
    Iterable<String>? Function(E)? getTags,
  }) {
    final filter = _filter.value;
    if (filter.empty || list.isEmpty) return list;
    return appPerformance.measureSync(
      Operation.searchFilter,
      () => filter.filter(list, getTitle, getTags: getTags),
    );
  }

  StreamSubscription<int>? _listener;

  @override
  void initialize() {
    super.initialize();
    if (searchType != .taiwanBangumi && searchType != .hongKongBangumi) {
      activeAccounts.searchRevision.addListener(_searchChanged);
    }
    _listener = session.reselected.listen((index) {
      if (!disposed && index == searchType.index) scrollController.animToTop();
    });
    queryData();
  }

  void _searchChanged() {
    if (disposed) return;
    session.publishCount(searchType, -1);
    replaceQuery();
  }

  @override
  List<T>? getDataList(R response) {
    return response.list;
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<R> response) {
    needsRetry = false;
    _emptyPage = false;
    if (isRefresh) {
      hadFilteredPage = false;
      session.publishCount(searchType, response.response.numResults ?? 0);
    }
    return false;
  }

  @override
  Future<LoadingState<R>> customGetData() {
    // The existing first request omits all optional filters. Subsequent
    // refreshes and pages include the category-specific defaults.
    final selected = _initialRequest ? null : options;
    _initialRequest = false;
    return SearchHttp.searchByType<R>(
      query: SearchQuery(searchType, keyword, page, options: selected),
      cancelToken: pageRead.token,
    );
  }

  @override
  Future<void> onReload() {
    scrollController.jumpToTop();
    return super.onReload();
  }

  bool needsRetry = false;
  bool _emptyPage = false;
  bool hadFilteredPage = false;
  final loadingNext = signal(false);
  bool get requiresManual => needsRetry || _emptyPage;
  final _pacing = PagePacing(const Duration(milliseconds: 1200));

  bool get hasKeywordFilter =>
      includeKeywords.isNotEmpty || excludeKeywords.isNotEmpty;

  @override
  bool consumeFilteredPage(R response) {
    if (!response.hasSourceRows) return false;
    _emptyPage = true;
    hadFilteredPage = true;
    return true;
  }

  @override
  void onPaginationFailure(Failure error) {
    needsRetry = true;
    loadingState.notifyMutation();
  }

  Future<void> loadMoreManually() => _nextPage(manual: true);
  @override
  Future<void> onLoadMore() => _nextPage(manual: false);

  Future<void> _nextPage({required bool manual}) async {
    if (isEnd || disposed) return;
    if (pageRead.pending case final pending?) return pending;
    final filtered = hasKeywordFilter;
    if (!manual &&
        (requiresManual || (filtered && _pacing.remaining > Duration.zero))) {
      return;
    }
    final current = _generation;
    loadingNext.value = true;
    try {
      await super.onLoadMore();
    } finally {
      if (!disposed && current == _generation) {
        if (filtered) _pacing.mark();
        loadingNext.value = false;
      }
    }
  }

  int _generation = 0;
  @override
  Future<void> onRefresh() {
    _generation++;
    _pacing.reset();
    loadingNext.value = false;
    needsRetry = false;
    _emptyPage = false;
    return super.onRefresh();
  }

  @override
  void release() {
    activeAccounts.searchRevision.removeListener(_searchChanged);
    _listener?.cancel();
    super.release();
  }
}
