import 'package:pilinarafuture/pages/follow_type/follow_same/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/same-following/input.dart';

FollowSamePage sameFollowing(RouteInput input) =>
    FollowSamePage(input: sameFollowingTarget.read(input));
