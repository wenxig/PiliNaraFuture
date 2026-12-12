import 'package:pilinarafuture/pages/fav/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

FavPage fav(RouteInput input) =>
    FavPage(initialIndex: input.arguments as int? ?? 0);
