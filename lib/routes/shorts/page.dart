import 'package:pilinarafuture/pages/shorts/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

ShortsPage shorts(RouteInput input) {
  final bv = input.params['bvid'];
  final args = input.arguments;
  String? optional(String key) => args is Map ? args[key] as String? : null;
  return ShortsPage(
    initialBvid: bv,
    initialAid: bv == null ? null : IdUtils.bv2av(bv),
    initialTitle: optional('title'),
    coverTag: optional('coverTag'),
    initialCover: optional('cover'),
  );
}
