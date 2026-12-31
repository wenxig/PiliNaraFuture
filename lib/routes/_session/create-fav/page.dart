import 'package:pilinarafuture/pages/fav_create/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

CreateFavPage createFav(RouteInput input) =>
    CreateFavPage(mediaId: input.params['mediaId']);
