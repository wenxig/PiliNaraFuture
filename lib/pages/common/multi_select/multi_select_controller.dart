import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

abstract class MultiSelectController<R, T> = CommonListController<R, T>
    with MultiSelectMixin<T>, DeleteItemMixin;

abstract class SelectionPageModel<R, T> = ListPageModel<R, T>
    with MultiSelectMixin<T>, DeleteItemMixin;
