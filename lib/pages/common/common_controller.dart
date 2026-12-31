import 'package:get/get.dart';

import 'package:pilinarafuture/presentation/page_model.dart';

export 'package:pilinarafuture/presentation/page_model.dart'
    show ScrollOrRefreshMixin, RefreshImplMixin;

// Routes still owned by the navigator use the same request lifecycle as
// subtree-owned models while their cross-page dependencies are migrated.
abstract class CommonController<R, T> extends GetxController
    with ScrollOrRefreshMixin, RefreshImplMixin, PageQuery<R, T> {
  @override
  bool get disposed => isClosed;

  @override
  void onClose() {
    closeQuery();
    super.onClose();
  }
}
