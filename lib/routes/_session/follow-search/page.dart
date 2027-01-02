import 'package:pilinarafuture/pages/follow_search/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

FollowSearchPage followSearch(RouteInput input) =>
    FollowSearchPage(mid: input.arguments as int);
