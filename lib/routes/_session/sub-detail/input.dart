import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

typedef SubscriptionDetail = ({int id, String? heroTag, SubItemModel? subInfo});

const subDetailTarget = SessionRoute<SubscriptionDetail, void>(
  RouteId.subDetail,
);
