import 'package:pilinarafuture/pages/member_upower_rank/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/upower-rank/input.dart';

UpowerRankPage upowerRank(RouteInput input) =>
    UpowerRankPage(input: upowerRankTarget.read(input));
