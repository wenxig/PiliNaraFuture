import 'package:pilinarafuture/models/common/member/web_ss_type.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

typedef ArchiveSeries = ({Object mid, String name, WebSsType type, Object id});

const ssWebTarget = SessionRoute<ArchiveSeries, void>(RouteId.ssWeb);
