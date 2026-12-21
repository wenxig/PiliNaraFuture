import 'package:pilinarafuture/pages/member_dynamics/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

MemberDynamicsPage memberDynamics(RouteInput input) =>
    MemberDynamicsPage(embedded: false, mid: input.positive('mid'));
