import 'package:pilinarafuture/pages/member_video_web/season_series/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/ss-web/input.dart';

MemberSSWeb ssWeb(RouteInput input) =>
    MemberSSWeb(input: ssWebTarget.read(input));
