import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/page_pacing.dart';
import 'package:pilinarafuture/features/discovery/data/feed.dart';
import 'package:pilinarafuture/features/discovery/data/preferences.dart';
import 'package:pilinarafuture/features/discovery/domain/pages.dart';
import 'package:pilinarafuture/features/discovery/presentation/session.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class HotController extends ListPageModel<HotVideoListData, HotVideoItemModel>
    with RecommendationSession {
  /// 开启过滤时，单轮无人工干预的最大请求页数（1 次初始请求 + 最多 2 次自动续拉）。
  static const int maxFilteredRequestsPerRound = 3;

  /// 开启过滤时，后续自动续拉及防连点的最小请求间隔（对齐搜索页 1200ms 策略）。
  static const Duration minFilterRequestInterval = Duration(milliseconds: 1200);

  HotController({
    Duration? requestInterval,
    int? maxRequestsPerRound,
    this._delay,
    DateTime Function()? now,
    this.isFilterActive,
  }) : _maxRequestsPerRound =
           maxRequestsPerRound ?? maxFilteredRequestsPerRound,
       _pacing = PagePacing(
         requestInterval ?? minFilterRequestInterval,
         elapsed: now == null
             ? null
             : () => Duration(microseconds: now().microsecondsSinceEpoch),
       );

  final int _maxRequestsPerRound;
  final Future<void> Function(Duration)? _delay;
  final PagePacing _pacing;
  final bool Function()? isFilterActive;

  final Signal<bool> isLoadingMore = signal(false);
  bool hasFilteredOut = false;
  bool hitAutoLoadCap = false;

  int _roundFetchCount = 0;

  bool get hasActiveFilter =>
      isFilterActive?.call() ?? discoveryPreferences.popularCanFilter;

  @override
  bool get endIfNullOrEmpty => false;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<HotVideoItemModel>? getDataList(HotVideoListData response) =>
      response.list;

  @override
  Future<LoadingState<HotVideoListData>> customGetData() =>
      DiscoveryFeed.popular(
        token: pageRead.token,
        pn: page,
        ps: 20,
      );

  @override
  Future<void> queryData([bool isRefresh = true]) {
    if (disposed || !isRefresh && (isEnd || hitAutoLoadCap)) {
      return Future.value();
    }
    return pageRead.run(
      (attempt) => _load(attempt, isRefresh),
      replace: isRefresh,
    );
  }

  Future<void> _load(ReadAttempt attempt, bool refresh) async {
    if (refresh) {
      _pacing.reset();
      page = 1;
      isEnd = false;
      hasFilteredOut = false;
      hitAutoLoadCap = false;
      _roundFetchCount = 0;
    }
    isLoadingMore.value = !refresh;
    try {
      while (attempt.current && !disposed) {
        final filter = hasActiveFilter;
        if (filter) {
          if (_roundFetchCount >= _maxRequestsPerRound) {
            hitAutoLoadCap = true;
            loadingState.notifyMutation();
            return;
          }
          // The first page and its immediate continuation can run back to
          // back. Subsequent requests and manual continuations are paced.
          final paced =
              _roundFetchCount >= 2 || _roundFetchCount == 0 && !refresh;
          if (paced && _pacing.remaining > Duration.zero) {
            await (_delay?.call(_pacing.remaining) ?? _pacing.wait());
            if (!attempt.current || disposed) return;
          }
        }
        final state = await observeLoad(
          refresh && page == 1 ? Operation.page : Operation.pagination,
          customGetData,
        );
        if (!attempt.current || disposed) return;
        _pacing.mark();
        if (state case Success(:final response)) {
          final rows = response.list;
          hasFilteredOut |= response.rawCount > rows.length;
          isEnd = response.noMore;
          page++;
          if (filter) _roundFetchCount++;
          hitAutoLoadCap =
              !isEnd && filter && _roundFetchCount >= _maxRequestsPerRound;
          if (rows.isEmpty && !isEnd && filter && !hitAutoLoadCap) continue;
          if (rows.isNotEmpty) handleListResponse(rows);
          final current = loadingState.peek().dataOrNull;
          if (refresh || current == null) {
            loadingState.value = Success(List.of(rows));
          } else {
            current.addAll(rows);
            loadingState.notifyMutation();
          }
        } else if (state case Failure failure
            when failure.kind != FailureKind.cancelled) {
          if (refresh) {
            if (!handleError(failure.errMsg)) loadingState.value = failure;
          } else {
            hitAutoLoadCap = true;
            loadingState.notifyMutation();
          }
        }
        return;
      }
    } finally {
      if (attempt.current && !disposed) isLoadingMore.value = false;
    }
  }

  @override
  void release() {
    super.release();
    _pacing.interrupt();
  }

  @override
  Future<void> onRefresh() => queryData(true);

  Future<void> onManualLoadMore() {
    if (isLoading || isEnd) return Future.value();
    _roundFetchCount = 0;
    hitAutoLoadCap = false;
    return queryData(false);
  }

  bool onUserScroll({bool nearBottom = false}) {
    if (!hasActiveFilter || isLoading) return false;
    if (_roundFetchCount > 0 || hitAutoLoadCap) {
      _roundFetchCount = 0;
      hitAutoLoadCap = false;
    }
    if (nearBottom && !isEnd) {
      onLoadMore();
    }
    return true;
  }

  void removeItem(HotVideoItemModel item) =>
      removeRow(item, beforeRemove: (_) => hasFilteredOut = true);
}
