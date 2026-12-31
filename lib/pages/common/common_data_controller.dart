import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/pages/common/common_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

abstract class CommonDataController<R, T> extends CommonController<R, T> {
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
