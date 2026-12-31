import 'package:pilinarafuture/pages/common/common_controller.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

abstract class CommonListController<R, T> = CommonController<R, T>
    with ListQuery<R, T>;
