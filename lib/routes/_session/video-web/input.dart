import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

typedef ArchiveOwner = ({Object mid, String name});

const videoWebTarget = SessionRoute<ArchiveOwner, void>(RouteId.videoWeb);
