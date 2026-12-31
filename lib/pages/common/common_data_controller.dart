import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/pages/common/common_controller.dart';
import 'package:get/get.dart';

abstract class CommonDataController<R, T> extends CommonController<R, T> {
  @override
  Rx<LoadingState<T>> loadingState = LoadingState<T>.loading().obs;

  @override
  Future<void> queryData([bool isRefresh = true]) async {
    if (isLoading) return;
    isLoading = true;
    final LoadingState<R> res = await loadPage(isRefresh);
    if (res is Success<R>) {
      if (!customHandleResponse(isRefresh, res)) {
        loadingState.value = res as LoadingState<T>;
      }
    } else {
      if (isRefresh && !handleError(res is Failure ? res.errMsg : null)) {
        loadingState.value = res as Failure;
      }
    }
    isLoading = false;
  }

  @override
  Future<void> onReload() {
    loadingState.value = LoadingState<T>.loading();
    return super.onReload();
  }
}
