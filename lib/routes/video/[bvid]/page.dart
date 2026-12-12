import 'package:pilinarafuture/pages/video/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

VideoDetailPageV videoV(RouteInput input) =>
    VideoDetailPageV(visitId: input.visitId, args: input.arguments as Map);
