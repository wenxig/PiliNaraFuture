import 'package:pilinarafuture/presentation/page_model.dart';

mixin PageOrderMixin<R, T> on ListQuery<R, T> {
  int get ps;
  int get count;

  bool _pageDesc = false;
  bool get pageDesc => _pageDesc;

  @override
  // page++;
  // page = 1;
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
    _pageDesc = value;
    return false;
  }
}
