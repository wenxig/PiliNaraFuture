import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/pages/shorts/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

ShortsPage shorts(RouteInput input) {
  final bv = input.params['bvid'];
  final args = input.arguments;
  return ShortsPage(
    initialBvid: bv,
    initialAid: bv == null ? null : IdUtils.bv2av(bv),
    initialTitle: args is Map ? args['title'] : null,
    initialCover: args is Map ? args['cover'] : null,
  );
}
