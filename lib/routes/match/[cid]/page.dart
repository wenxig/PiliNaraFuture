import 'package:pilinarafuture/pages/match_info/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

MatchInfoPage matchInfo(RouteInput input) =>
    MatchInfoPage(id: input.params['cid']!);
