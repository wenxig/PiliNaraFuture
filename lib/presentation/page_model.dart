import 'dart:async';

import 'package:flutter/widgets.dart' show GlobalKey, ScrollController;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/presentation/refresh.dart' show AppRefreshState;
import 'package:pilinarafuture/presentation/refresh_tabs.dart';
import 'package:pilinarafuture/runtime/throttle.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

mixin RefreshImplMixin on ScrollOrRefreshMixin {
  @override
  final GlobalKey<AppRefreshState> refreshKey = .new();

  @override
  Future<void> showRefresh() => refreshKey.currentState?.show() ?? onRefresh();
}

mixin ScrollOrRefreshMixin implements RefreshTarget {
  ScrollController get scrollController;

  GlobalKey<AppRefreshState>? get refreshKey => null;

  bool get disposed;
  final _topOrRefresh = Throttle();
  final _topAndRefresh = Throttle();

  bool beginRefresh({required bool scrollFirst}) =>
      !disposed && (scrollFirst ? _topAndRefresh : _topOrRefresh).tryAcquire();

  @override
  Future<void> animateToTop() => scrollController.animToTop();

  Future<void> onRefresh();

  @override
  void toTopAndRefresh() {
    if (!beginRefresh(scrollFirst: true)) return;
    _scrollThenRefresh();
  }

  Future<void> _scrollThenRefresh() async {
    if (scrollController.hasClients && scrollController.position.pixels != 0) {
      await animateToTop();
    }
    if (!disposed) await showRefresh();
  }

  @override
  Future<void> showRefresh() => onRefresh();

  @override
  void toTopOrRefresh() {
    if (scrollController.hasClients) {
      if (scrollController.position.pixels == 0) {
        if (beginRefresh(scrollFirst: false)) showRefresh();
      } else {
        animateToTop();
      }
    }
  }
}

/// Shared request state for list and single-object pages. The view owner
/// decides when the query ends. Disposing closes and invalidates the slot.
mixin PageQuery<R, T> on RefreshImplMixin {
  @override
  final ScrollController scrollController = ScrollController();

  final pageRead = RequestSlot();
  bool get isLoading => pageRead.busy;
  Signal<LoadingState<Object?>> get loadingState;

  Future<LoadingState<R>> customGetData();

  Future<void> queryData([bool isRefresh = true]) {
    if (disposed) return Future<void>.value();
    return pageRead.run((attempt) async {
      final result = await observeLoad<R>(
        isRefresh ? Operation.page : Operation.pagination,
        () async {
          try {
            final response = await customGetData();
            if (!attempt.current || disposed) {
              return const Failure(null, kind: FailureKind.cancelled);
            }
            if (response is Success<R>) {
              applyPage(isRefresh, response);
            }
            return response;
          } on Failure catch (failure) {
            return failure;
          } catch (_) {
            if (!attempt.current || disposed) {
              return const Failure(null, kind: FailureKind.cancelled);
            }
            return Failure(
              tr('http.response.invalid'),
              kind: FailureKind.malformed,
            );
          }
        },
      );
      if (!attempt.current || disposed) return;
      if (result case final Failure error
          when error.kind != FailureKind.cancelled) {
        if (!isRefresh) {
          onPaginationFailure(error);
        } else if (!handleError(error.errMsg)) {
          loadingState.value = error;
        }
      }
    });
  }

  // The current rows remain usable when a later page fails. Views with a
  // footer may offer a retry without converting the whole list to a failure.
  void onPaginationFailure(Failure error) {}

  void applyPage(bool isRefresh, Success<R> response);

  bool customHandleResponse(bool isRefresh, Success<R> response) {
    return false;
  }

  bool handleError(String? errMsg) {
    return false;
  }

  @override
  Future<void> onRefresh() {
    pageRead.invalidate();
    return queryData();
  }

  Future<void> onLoadMore() {
    return queryData(false);
  }

  Future<void> onReload() {
    return onRefresh();
  }

  void closeQuery() {
    pageRead.close();
    scrollController.dispose();
  }
}

abstract class PageModel<R, T> extends ViewModel
    with ScrollOrRefreshMixin, RefreshImplMixin, PageQuery<R, T> {
  @override
  void release() {
    closeQuery();
    super.release();
  }
}

mixin ListQuery<R, T> on PageQuery<R, T> {
  Future<void> replaceQuery() {
    pageRead.invalidate();
    return onReload();
  }

  int page = 1;
  bool isEnd = false;
  bool get endIfNullOrEmpty => true;

  /// A locally filtered server page has consumed its cursor. The caller
  /// decides how to present the next page without looping automatically.
  bool consumeFilteredPage(R response) => false;
  bool get hasFooter => false;

  @override
  Signal<LoadingState<List<T>?>> loadingState = signal(
    LoadingState<List<T>?>.loading(),
  );

  /// Remove only the original row, even if a different page now contains the
  /// same video. Publish a new list so the outgoing tile can finish its exit.
  void removeRow(T item, {void Function(int index)? beforeRemove}) =>
      replaceRow(item, <T>[], beforeRemove: beforeRemove);

  void replaceRow(
    T item,
    Iterable<T> replacements, {
    void Function(int index)? beforeRemove,
  }) {
    if (disposed) return;
    final rows = loadingState.peek().dataOrNull;
    if (rows == null) return;
    final index = rows.indexWhere((row) => identical(item, row));
    if (index < 0) return;
    beforeRemove?.call(index);
    loadingState.value = Success(
      List<T>.of(rows)..replaceRange(index, index + 1, replacements),
    );
  }

  /// Resolve an async acknowledgement against current rows, never against
  /// a position captured before an intervening refresh or another removal.
  int removeRows(bool Function(T row) matches) {
    if (disposed) return 0;
    final rows = loadingState.peek().dataOrNull;
    if (rows == null) return 0;
    final size = rows.length;
    rows.removeWhere(matches);
    final removed = size - rows.length;
    if (removed > 0) loadingState.notifyMutation();
    return removed;
  }

  void handleListResponse(List<T> dataList) {}

  List<T>? getDataList(R response) {
    return response as List<T>?;
  }

  void checkIsEnd(int length) {}

  @override
  Future<void> queryData([bool isRefresh = true]) =>
      !isRefresh && isEnd ? Future<void>.value() : super.queryData(isRefresh);

  @override
  void applyPage(bool isRefresh, Success<R> response) {
    if (!customHandleResponse(isRefresh, response)) {
      final rows = getDataList(response.response);
      if (rows == null || rows.isEmpty) {
        if (consumeFilteredPage(response.response)) {
          page++;
        } else if (endIfNullOrEmpty) {
          isEnd = true;
        }
        if (isRefresh) {
          loadingState.value = Success(rows == null ? null : List<T>.of(rows));
        } else if (hasFooter) {
          loadingState.notifyMutation();
        }
        return;
      }
      handleListResponse(rows);
      final current = loadingState.value.dataOrNull;
      if (isRefresh || current == null) {
        checkIsEnd(rows.length);
        // The first page may be a covariant subtype (e.g. only videos).
        // Later pages must still accept every T, including a different type.
        loadingState.value = Success(List<T>.of(rows));
      } else {
        current.addAll(rows);
        checkIsEnd(current.length);
        loadingState.notifyMutation();
      }
    }
    page++;
  }

  @override
  Future<void> onRefresh() {
    page = 1;
    isEnd = false;
    return super.onRefresh();
  }

  @override
  Future<void> onReload() {
    loadingState.value = LoadingState<List<T>?>.loading();
    return super.onReload();
  }
}

abstract class ListPageModel<R, T> = PageModel<R, T> with ListQuery<R, T>;

mixin DetailQuery<R, T> on PageQuery<R, T> {
  @override
  Signal<LoadingState<T>> loadingState = signal(LoadingState<T>.loading());

  @override
  void applyPage(bool isRefresh, Success<R> response) {
    if (!customHandleResponse(isRefresh, response)) {
      loadingState.value = response as LoadingState<T>;
    }
  }

  @override
  Future<void> onReload() {
    loadingState.value = LoadingState<T>.loading();
    return super.onReload();
  }
}

abstract class DetailPageModel<R, T> = PageModel<R, T> with DetailQuery<R, T>;
