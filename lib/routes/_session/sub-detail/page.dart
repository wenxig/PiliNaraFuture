import 'package:pilinarafuture/pages/subscription_detail/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/sub-detail/input.dart';

SubDetailPage subDetail(RouteInput input) =>
    SubDetailPage(input: subDetailTarget.read(input));
