import 'package:pilinarafuture/pages/follow_type/followed/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/followed/input.dart';

FollowedPage followed(RouteInput input) =>
    FollowedPage(input: followedTarget.read(input));
