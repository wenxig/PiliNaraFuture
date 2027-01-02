import 'package:pilinarafuture/pages/later_search/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/later-search/input.dart';

LaterSearchPage laterSearch(RouteInput input) =>
    LaterSearchPage(input: laterSearchTarget.read(input));
