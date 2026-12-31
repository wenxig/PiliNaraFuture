import 'package:pilinarafuture/pages/fav_search/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/fav-search/input.dart';

FavSearchPage favSearch(RouteInput input) =>
    FavSearchPage(input: favSearchTarget.read(input));
