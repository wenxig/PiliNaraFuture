import 'package:pilinarafuture/pages/member_guard/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/member-guard/input.dart';

MemberGuard memberGuard(RouteInput input) =>
    MemberGuard(input: memberGuardTarget.read(input));
