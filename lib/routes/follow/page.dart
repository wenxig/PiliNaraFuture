import 'package:pilinarafuture/pages/follow/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

FollowPage follow(RouteInput input) {
  final args = input.arguments as Map?;
  return FollowPage(
    userId: args?['mid'] as int?,
    userName: args?['name'] as String?,
  );
}
