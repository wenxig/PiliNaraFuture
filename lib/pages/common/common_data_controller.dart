import 'package:pilinarafuture/pages/common/common_controller.dart';
import 'package:pilinarafuture/presentation/page_model.dart';

abstract class CommonDataController<R, T> = CommonController<R, T>
    with DetailQuery<R, T>;
