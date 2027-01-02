import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

mixin PageOrderMixin<R, T> on ListQuery<R, T> {
  int get ps;
  int get count;

  final _pageDesc = signal(false);
  bool get pageDesc => _pageDesc.value;

  @override
  set page(int value) {
    if (pageDesc) {
      if (value == 1) {
        super.page = (count / ps).ceil();
      } else {
        super.page--;
      }
    } else {
      super.page = value;
    }
  }

  void updatePageOrder(bool value) {
    if (updatePageOrderOnly(value)) return;
    onReload();
  }

  bool updatePageOrderOnly(bool value) {
    if (count == 0) return true;
    _pageDesc.value = value;
    return false;
  }
}
