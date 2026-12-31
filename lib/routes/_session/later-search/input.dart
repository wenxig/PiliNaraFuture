import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

typedef LaterSearch = ({int mid, int count});

const laterSearchTarget = SessionRoute<LaterSearch, void>(RouteId.laterSearch);
