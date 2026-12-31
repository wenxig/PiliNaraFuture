import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';

abstract class MultiSelectController<R, T> = CommonListController<R, T>
    with MultiSelectMixin<T>, DeleteItemMixin;
