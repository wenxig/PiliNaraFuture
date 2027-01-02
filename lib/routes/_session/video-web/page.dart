import 'package:pilinarafuture/pages/member_video_web/archive/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/video-web/input.dart';

MemberVideoWeb videoWeb(RouteInput input) =>
    MemberVideoWeb(input: videoWebTarget.read(input));
