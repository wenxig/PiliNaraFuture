import 'dart:async';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/page_pacing.dart';
import 'package:pilinarafuture/features/search/domain/filter.dart';
import 'package:pilinarafuture/features/search/domain/query.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/search_result/controller.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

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
    _listener = session.reselected.listen((index) {
      if (!disposed && index == searchType.index) scrollController.animToTop();
    });
    queryData();
  }

  @override
  List<T>? getDataList(R response) {
    return response.list;
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<R> response) {
    if (isRefresh) {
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

  Future<void> loadMoreManually() => super.onLoadMore();

  final _pacing = PagePacing(const Duration(milliseconds: 1200));

  bool get hasKeywordFilter =>
      includeKeywords.isNotEmpty || excludeKeywords.isNotEmpty;

  @override
  Future<void> onLoadMore() async {
    if (!hasKeywordFilter) return super.onLoadMore();
    if (_pacing.remaining > Duration.zero || isEnd || disposed) return;
    if (pageRead.pending case final pending?) return pending;
    final current = _generation;
    await super.onLoadMore();
    if (!disposed && current == _generation) _pacing.mark();
  }

  int _generation = 0;
  @override
  Future<void> onRefresh() {
    _generation++;
    _pacing.reset();
    return super.onRefresh();
  }

  @override
  void release() {
    _listener?.cancel();
    super.release();
  }
}
