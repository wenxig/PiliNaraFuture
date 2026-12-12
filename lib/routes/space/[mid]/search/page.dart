import 'package:pilinarafuture/pages/member_search/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

MemberSearchPage memberSearch(RouteInput input) => MemberSearchPage(
  mid: input.params['mid']!,
  uname: input.params['uname'],
  keyword: input.params['q'],
  dynamics: input.params['tab'] == 'dynamic',
);
