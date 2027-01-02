import 'package:pilinarafuture/pages/setting/pages/bar_set.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/settings/bar_order.dart';

BarSetPage barSetting(RouteInput input) =>
    BarSetPage(layout: input.arguments as BarLayout);
