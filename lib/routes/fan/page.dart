import 'package:pilinarafuture/pages/fan/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

FansPage fan(RouteInput input) {
  final args = input.arguments as Map?;
  return FansPage(
    userId: args?['mid'] as int?,
    userName: args?['name'] as String?,
  );
}
