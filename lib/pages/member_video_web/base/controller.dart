import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show ReloadMixin;
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

const int ps = 30;

abstract class BaseVideoWebCtr<R, T, V> extends ListPageModel<R, T>
    with ReloadMixin {
  BaseVideoWebCtr(this.mid);
  final Object mid;

  int? totalPage;
  int? count;
  Signal<V> get order;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  void checkIsEnd(int length) {
    if (totalPage != null && page >= totalPage!) {
      isEnd = true;
    } else if (count != null && length >= count!) {
      isEnd = true;
    }
  }

  void queryBySort(V value) {
    if (disposed || order.peek() == value) return;
    order.value = value;
    replaceQuery();
  }

  void jumpToPage(int page) {
    if (disposed || page < 1 || page > (totalPage ?? page)) return;
    pageRead.invalidate();
    isEnd = false;
    reload = true;
    this.page = page;
    loadingState.value = LoadingState.loading();
    queryData();
  }

  @override
  Future<void> onReload() {
    reload = true;
    return super.onReload();
  }
}
