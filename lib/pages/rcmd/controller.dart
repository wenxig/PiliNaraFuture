import 'package:collection/collection.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/discovery/application/recommendations.dart';
import 'package:pilinarafuture/features/discovery/data/feed.dart';
import 'package:pilinarafuture/features/discovery/data/preferences.dart';
import 'package:pilinarafuture/features/discovery/domain/order.dart';
import 'package:pilinarafuture/features/discovery/presentation/session.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/settings/recommendations.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

class RcmdController extends ListPageModel<List<Recommendation>, Recommendation>
    with RecommendationSession {
  RcmdController({this.read = DiscoveryFeed.source});
  final ReadRecommendations read;

  RecommendationPages? _pages;
  RecommendationBuffer _buffer = RecommendationBuffer();
  List<RcmdSource> _sources = prefs.rcmdSources;
  int? lastRefreshAt;
  bool _refreshRequested = false;
  bool _replace = false;
  double _lastScrollOffset = 0;
  bool paused = false;
  final continuing = signal(false);
  void Function()? _detach;

  @override
  void initialize() {
    super.initialize();
    _detach = prefs.observe({
      K.rcmdSources: _switchSources,
      K.rcmdMode: _switchSources,
      K.rcmdSource: _switchSources,
      K.appRcmd: _switchSources,
      K.enableSaveLastData: _retentionChanged,
      K.savedRcmdTip: _retentionChanged,
      K.rcmdLoadLimit: loadingState.notifyMutation,
    });
    scrollController.addListener(_loadMoreOnScroll);
    page = 0;
    queryData();
  }

  @override
  void release() {
    _detach?.call();
    super.release();
  }

  void removeRecommendation(Recommendation item) => removeRow(
    item,
    beforeRemove: (index) {
      if (lastRefreshAt case final marker? when index < marker) {
        lastRefreshAt = marker - 1;
      }
    },
  );

  void _retentionChanged() {
    lastRefreshAt = null;
    loadingState.notifyMutation();
  }

  void _switchSources() {
    final sources = prefs.rcmdSources;
    if (const ListEquality<RcmdSource>().equals(_sources, sources)) return;
    _sources = sources;
    replaceQuery();
  }

  @override
  Future<void> replaceQuery() {
    if (disposed) return Future.value();
    _reset();
    return super.replaceQuery();
  }

  void _reset() {
    _pages = null;
    _buffer = RecommendationBuffer();
    _replace = true;
    paused = false;
    lastRefreshAt = null;
    page = 0;
  }

  void _loadMoreOnScroll() {
    if (scrollController.positions.length != 1) return;
    final position = scrollController.position;
    final movingDown = position.pixels > _lastScrollOffset;
    _lastScrollOffset = position.pixels;
    if (!paused &&
        !isLoading &&
        movingDown &&
        position.extentBefore > 0 &&
        position.extentAfter < 200 &&
        prefs.rcmdLoadLimit > 0) {
      onLoadMore();
    }
  }

  Future<void> resume() async {
    if (disposed || continuing.peek() || isLoading) return;
    continuing.value = true;
    try {
      await queryData(false);
    } finally {
      if (!disposed) continuing.value = false;
    }
  }

  @override
  Future<LoadingState<List<Recommendation>>> customGetData() =>
      _pages!.fetch(pageRead.token!, restart: _refreshRequested);

  @override
  Future<void> queryData([bool isRefresh = true]) {
    if (disposed) return Future.value();
    if (pageRead.pending case final pending?) {
      appPerformance.recordCache(.recommendationBatch, .shared);
      _refreshRequested |= isRefresh;
      return pending;
    }
    _refreshRequested = isRefresh || !loadingState.peek().isSuccess;
    return pageRead.run(_load);
  }

  Future<void> _load(ReadAttempt attempt) async {
    while (attempt.current && !disposed) {
      final rules = discoveryPreferences.rules;
      if (_pages != null && !identical(_pages!.rules, rules)) {
        _reset();
        _refreshRequested = true;
      }
      _pages ??= RecommendationPages(
        sources: _sources,
        rules: rules,
        read: read,
      );
      final cached = _buffer.available;
      appPerformance.recordCache(.recommendationBatch, cached ? .hit : .miss);
      // A cached slice can also be requested by the last tile during layout.
      LoadingState<List<Recommendation>>? result;
      if (cached) {
        // Keep cache delivery asynchronous, including requests triggered by layout.
        await Future<void>.value();
      } else {
        result = await observeLoad(
          _refreshRequested ? Operation.page : Operation.pagination,
          customGetData,
        );
      }
      if (!attempt.current || disposed) return;
      if (!identical(discoveryPreferences.rules, rules)) continue;
      if (result case Failure failure) {
        if (failure.kind == FailureKind.cancelled) return;
        if (_refreshRequested &&
            (_replace ||
                !prefs.read(K.enableSaveLastData) ||
                !loadingState.peek().isSuccess)) {
          lastRefreshAt = null;
          loadingState.value = failure;
        } else {
          paused = true;
          loadingState.notifyMutation();
          failure.toast();
        }
      } else {
        if (result case Success(:final response)) _buffer.store(response);
        _publish();
      }
      return;
    }
  }

  void _publish() {
    final refresh = _refreshRequested;
    final rows = loadingState.peek().dataOrNull;
    final slice = _buffer.take(
      prefs.rcmdLoadLimit,
      refresh: refresh,
      retain: refresh && !_replace && prefs.read(K.enableSaveLastData)
          ? rows
          : null,
    );
    paused = slice.fresh == 0;
    _replace = false;
    if (refresh || rows == null) {
      page = 1;
      lastRefreshAt = prefs.read(K.savedRcmdTip) ? slice.marker : null;
      loadingState.value = Success(slice.items);
    } else {
      page++;
      rows.addAll(slice.items);
      loadingState.notifyMutation();
    }
  }

  @override
  Future<void> onRefresh() => queryData();
}
