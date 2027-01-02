import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

typedef LikeDetail = ({String cardId, String? uri, int counts});

const msgLikeDetailTarget = SessionRoute<LikeDetail, void>(
  RouteId.msgLikeDetail,
);
