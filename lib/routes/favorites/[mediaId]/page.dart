import 'package:pilinarafuture/pages/fav_detail/view.dart';
import 'package:pilinarafuture/router/route_input.dart';

FavDetailPage favDetail(RouteInput input) => FavDetailPage(
  id: input.positive('mediaId'),
  heroTag: input.params['heroTag'],
);
