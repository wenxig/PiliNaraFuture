import 'dart:async';

import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/widgets.dart' show GlobalKey, ScrollController;
import 'package:get/get.dart';

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart'
    show RefreshIndicatorState;
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

mixin RefreshImplMixin on ScrollOrRefreshMixin {
  @override
  final GlobalKey<RefreshIndicatorState> refreshKey = .new();

  @override
  Future<void> showRefresh() => refreshKey.currentState?.show() ?? onRefresh();
}

mixin ScrollOrRefreshMixin {
  ScrollController get scrollController;

  GlobalKey<RefreshIndicatorState>? get refreshKey => null;

  String get topOrRefreshThrottleKey =>
      'topOrRefresh_${identityHashCode(this)}';

  String get topAndRefreshThrottleKey =>
      'topAndRefresh_${identityHashCode(this)}';

  Future<void> animateToTop() => scrollController.animToTop();

  Future<void> onRefresh();

  void toTopAndRefresh() {
    EasyThrottle.throttle(
      topAndRefreshThrottleKey,
      const Duration(milliseconds: 500),
      () async {
        if (scrollController.hasClients &&
            scrollController.position.pixels != 0) {
          await animateToTop();
        }
        await showRefresh();
      },
    );
  }

  Future<void> showRefresh() => onRefresh();

  void toTopOrRefresh() {
    if (scrollController.hasClients) {
      if (scrollController.position.pixels == 0) {
        EasyThrottle.throttle(
          topOrRefreshThrottleKey,
          const Duration(milliseconds: 500),
          showRefresh,
        );
      } else {
        animateToTop();
      }
    }
  }
}

abstract class CommonController<R, T> extends GetxController
    with ScrollOrRefreshMixin, RefreshImplMixin {
  @override
  final ScrollController scrollController = ScrollController();

  final pageRead = RequestSlot();
  bool get isLoading => pageRead.busy;
  Signal<LoadingState> get loadingState;

  Future<LoadingState<R>> customGetData();

  Future<void> queryData([bool isRefresh = true]) {
    if (isClosed) return Future<void>.value();
    return pageRead.run((attempt) async {
      final result = await observeLoad<R>(
        isRefresh ? Operation.page : Operation.pagination,
        () async {
          try {
            final response = await customGetData();
            if (!attempt.current || isClosed) {
              return const Failure(null, kind: FailureKind.cancelled);
            }
            if (response is Success<R>) {
              applyPage(isRefresh, response);
            }
            return response;
          } on Failure catch (failure) {
            return failure;
          } catch (_) {
            if (!attempt.current || isClosed) {
              return const Failure(null, kind: FailureKind.cancelled);
            }
            return Failure(
              tr('http.response.invalid'),
              kind: FailureKind.malformed,
            );
          }
        },
      );
      if (!attempt.current || isClosed || !isRefresh) return;
      if (result case final Failure error
          when error.kind != FailureKind.cancelled) {
        if (!handleError(error.errMsg)) loadingState.value = error;
      }
    });
  }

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

  @override
  void onClose() {
    pageRead.close();
    scrollController.dispose();
    super.onClose();
  }
}
