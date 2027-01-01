import 'package:collection/collection.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/rcmd_quality.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

typedef _RcmdBatchContext = ({
  Account account,
  List<RcmdSource> sources,
  List<Object?> filters,
});

class RcmdController
    extends
        ListPageModel<List<BaseRcmdVideoItemModel>, BaseRcmdVideoItemModel> {
  late bool enableSaveLastData = Pref.enableSaveLastData;
  List<RcmdSource> rcmdSources = Pref.rcmdSources;
  int? lastRefreshAt;
  late bool savedRcmdTip = Pref.savedRcmdTip;

  final _sourcePages = <RcmdSource, int>{};
  final _pendingVideos = <BaseRcmdVideoItemModel>[];
  DateTime? _pendingFetchedAt;
  _RcmdBatchContext? _batchContext;
  static const _pendingMaxAge = Duration(minutes: 30);
  double _lastScrollOffset = 0;
  bool _replaceOnNextBatch = false;
  bool _refreshRequested = false;
  Future<void>? _loadingFuture;
  @override
  bool get isLoading => _loadingFuture != null;
  int _generation = 0;

  @override
  bool get isEnd => false;

  void Function()? _detach;

  @override
  void release() {
    _detach?.call();
    super.release();
  }

  /// A menu may finish after a refresh, a deletion or a switch of accounts.
  /// Only the actual recommendation that opened it can be removed.
  void removeRecommendation(BaseRcmdVideoItemModel item) {
    if (disposed) return;
    final rows = loadingState.peek().dataOrNull;
    if (rows == null) return;
    final index = rows.indexWhere((row) => identical(item, row));
    if (index < 0) return;
    if (lastRefreshAt case final marker? when index < marker) {
      lastRefreshAt = marker - 1;
    }
    loadingState.value = Success(rows.toList()..removeAt(index));
  }

  void _updateRetention() {
    enableSaveLastData = Pref.enableSaveLastData;
    savedRcmdTip = Pref.savedRcmdTip;
    lastRefreshAt = null;
    loadingState.notifyMutation();
  }

  @override
  void initialize() {
    super.initialize();
    _detach = prefs.observe({
      K.rcmdSources: () => switchSources(Pref.rcmdSources),
      K.enableSaveLastData: _updateRetention,
      K.savedRcmdTip: _updateRetention,
    });
    scrollController.addListener(_loadMoreOnScroll);
    page = 0;
    queryData();
  }

  void _loadMoreOnScroll() {
    if (scrollController.positions.length != 1) return;
    final position = scrollController.position;
    final movingDown = position.pixels > _lastScrollOffset;
    _lastScrollOffset = position.pixels;
    if (Pref.rcmdLoadLimit > 0 &&
        !isLoading &&
        movingDown &&
        position.extentBefore > 0 &&
        position.extentAfter < 200) {
      onLoadMore();
    }
  }

  Future<LoadingState<List<BaseRcmdVideoItemModel>>> _fetch(
    RcmdSource source,
    int freshIdx,
  ) async {
    try {
      return await switch (source) {
        RcmdSource.app => VideoHttp.rcmdVideoListApp(freshIdx: freshIdx),
        RcmdSource.web => VideoHttp.rcmdVideoList(freshIdx: freshIdx, ps: 20),
        RcmdSource.desktop => VideoHttp.rcmdVideoList(
          freshIdx: freshIdx,
          ps: 30,
          desktop: true,
        ),
      };
    } catch (e) {
      return Failure(e.toString());
    }
  }

  @override
  Future<LoadingState<List<BaseRcmdVideoItemModel>>> customGetData() async {
    final generation = _generation;
    final sources = List<RcmdSource>.of(rcmdSources);
    final results = await Future.wait([
      for (final source in sources) _fetch(source, _sourcePages[source] ?? 0),
    ]);
    if (disposed || generation != _generation) return const Success([]);

    final lists = <List<BaseRcmdVideoItemModel>>[];
    Failure? error;
    for (var i = 0; i < results.length; i++) {
      switch (results[i]) {
        case Success(:final response):
          lists.add(response);
          _sourcePages[sources[i]] = (_sourcePages[sources[i]] ?? 0) + 1;
        case Failure failure:
          error = failure;
          logger.w('${sources[i].label}推荐获取失败: $failure');
        default:
      }
    }
    if (lists.isEmpty) {
      return error ?? Failure(tr('pages.rcmd.controller.error_fef75faa'));
    }
    if (sources.length == 1) {
      return Success(RcmdQuality.improve(lists.single));
    }

    final merged = <BaseRcmdVideoItemModel>[];
    for (var index = 0; lists.any((list) => index < list.length); index++) {
      for (final list in lists) {
        if (index >= list.length) continue;
        merged.add(list[index]);
      }
    }
    return Success(RcmdQuality.improve(merged));
  }

  _RcmdBatchContext _readBatchContext() => (
    account: activeAccounts.get(.recommend),
    sources: List<RcmdSource>.of(rcmdSources),
    filters: <Object?>[
      Pref.banWordForRecommend,
      Pref.banWordForRecommendUpName,
      Pref.banWordForZone,
      Pref.minDurationForRcmd,
      Pref.minPlayForRcmd,
      Pref.minLikeRatioForRecommend,
      Pref.exemptFilterForFollowed,
      Pref.removeBlockedRcmd,
      Set<int>.of(people.blocked),
      people.allowed.keys.toSet(),
      people.hiddenRecommendations.keys.toSet(),
    ],
  );

  bool _hasBatchContextChanged(_RcmdBatchContext context) {
    final previous = _batchContext;
    const equality = DeepCollectionEquality();
    return previous == null ||
        previous.account != context.account ||
        !equality.equals(previous.sources, context.sources) ||
        !equality.equals(previous.filters, context.filters);
  }

  void _invalidateBatchContext(_RcmdBatchContext context) {
    final accountChanged =
        _batchContext != null && _batchContext!.account != context.account;
    _batchContext = context;
    _generation++;
    _pendingVideos.clear();
    _pendingFetchedAt = null;
    _sourcePages.clear();
    page = 0;
    _loadingFuture = null;
    _refreshRequested = false;
    if (accountChanged) _replaceOnNextBatch = true;
  }

  @override
  Future<void> queryData([bool isRefresh = true]) {
    if (disposed) return Future.value();
    final context = _readBatchContext();
    if (_hasBatchContextChanged(context)) _invalidateBatchContext(context);
    if (_loadingFuture != null) {
      _refreshRequested |= isRefresh;
      return _loadingFuture!;
    }
    return _loadingFuture = _loadBatch(isRefresh);
  }

  Future<void> _loadBatch(bool isRefresh) async {
    if (_replaceOnNextBatch ||
        loadingState.value is! Success<List<BaseRcmdVideoItemModel>?>) {
      isRefresh = true;
    }
    final generation = _generation;
    try {
      if (_pendingFetchedAt != null &&
          DateTime.now().difference(_pendingFetchedAt!) >= _pendingMaxAge) {
        _pendingVideos.clear();
        _pendingFetchedAt = null;
      }
      final usePending = _pendingVideos.isNotEmpty;
      if (isRefresh) {
        if (!usePending) _sourcePages.clear();
      }
      // 缓存也异步交付，避免列表构建时触发加载更多并立即修改响应式列表。
      final res = await (usePending
          ? Future.value(Success(_pendingVideos))
          : observeLoad(
              isRefresh ? Operation.page : Operation.pagination,
              customGetData,
            ));
      if (disposed || generation != _generation) return;
      isRefresh |= _refreshRequested;
      final context = _readBatchContext();
      if (_hasBatchContextChanged(context)) {
        _invalidateBatchContext(context);
        return await queryData(isRefresh);
      }
      _refreshRequested = false;
      if (res case Success(:final response)) {
        if (!usePending) {
          _pendingVideos.addAll(response);
          _pendingFetchedAt = DateTime.now();
        }
        final limit = Pref.rcmdLoadLimit;
        final count = limit > 0 && limit < _pendingVideos.length
            ? limit
            : _pendingVideos.length;
        final items = _pendingVideos.sublist(0, count);
        _pendingVideos.removeRange(0, count);
        if (_pendingVideos.isEmpty) _pendingFetchedAt = null;
        if (isRefresh) {
          int? nextRefreshAt;
          if (enableSaveLastData && !_replaceOnNextBatch) {
            if (loadingState.value case Success(:final response)) {
              if (response != null && response.isNotEmpty) {
                nextRefreshAt = savedRcmdTip ? items.length : null;
                items.addAll(
                  response.length > 200 ? response.take(50) : response,
                );
              }
            }
          }
          page = 0;
          lastRefreshAt = nextRefreshAt;
          loadingState.value = Success(items);
        } else if (loadingState.value case Success(:final response)) {
          response?.addAll(items);
          loadingState.notifyMutation();
        }
        _replaceOnNextBatch = false;
        page++;
      } else if (res case Failure failure) {
        if (isRefresh &&
            (_replaceOnNextBatch ||
                !enableSaveLastData ||
                loadingState.value
                    is! Success<List<BaseRcmdVideoItemModel>?>)) {
          lastRefreshAt = null;
          loadingState.value = failure;
        } else {
          failure.toast();
        }
      }
    } finally {
      if (generation == _generation) {
        _loadingFuture = null;
      }
    }
  }

  @override
  Future<void> onRefresh() {
    return queryData();
  }

  Future<void> switchSources(List<RcmdSource> sources) {
    rcmdSources = List.of(sources);
    return onReload();
  }
}
