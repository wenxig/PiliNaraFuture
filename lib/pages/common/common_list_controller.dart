import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/pages/common/common_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

abstract class CommonListController<R, T> extends CommonController<R, T> {
  Future<void> replaceQuery() {
    pageRead.invalidate();
    return onReload();
  }

  int page = 1;
  bool isEnd = false;
  bool get endIfNullOrEmpty => true;
  bool get hasFooter => false;

  @override
  Signal<LoadingState<List<T>?>> loadingState = signal(
    LoadingState<List<T>?>.loading(),
  );

  void handleListResponse(List<T> dataList) {}

  List<T>? getDataList(R response) {
    return response as List<T>?;
  }

  void checkIsEnd(int length) {}

  @override
  Future<void> queryData([bool isRefresh = true]) =>
      !isRefresh && isEnd ? Future<void>.value() : super.queryData(isRefresh);

  @override
  void applyPage(bool isRefresh, Success<R> result) {
    if (!customHandleResponse(isRefresh, result)) {
      final rows = getDataList(result.response);
      if (rows == null || rows.isEmpty) {
        if (endIfNullOrEmpty) isEnd = true;
        if (isRefresh) {
          loadingState.value = Success(rows?.toList());
        } else if (hasFooter) {
          loadingState.notifyMutation();
        }
        return;
      }
      handleListResponse(rows);
      final current = loadingState.value.dataOrNull;
      if (isRefresh || current == null) {
        checkIsEnd(rows.length);
        // Keep the list growable without mutating a cached or protobuf source.
        loadingState.value = Success(rows.toList());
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
