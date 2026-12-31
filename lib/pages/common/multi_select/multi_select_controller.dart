import 'package:pilinarafuture/pages/common/multi_select/base.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

abstract class SelectionPageModel<R, T> = ListPageModel<R, T>
    with MultiSelectMixin<T>, DeleteItemMixin;
