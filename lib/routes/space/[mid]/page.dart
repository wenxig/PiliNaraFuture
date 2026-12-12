import 'package:pilinarafuture/pages/member/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

MemberPage member(RouteInput input) => MemberPage(
  mid: input.positive('mid'),
  fromViewAid: input.params['from_view_aid'],
);
