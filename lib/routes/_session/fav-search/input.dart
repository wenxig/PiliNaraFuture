import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

typedef FavoriteSearch = ({
  int type,
  int mediaId,
  bool isOwner,
  int count,
  String title,
});

const favSearchTarget = SessionRoute<FavoriteSearch, void>(RouteId.favSearch);
