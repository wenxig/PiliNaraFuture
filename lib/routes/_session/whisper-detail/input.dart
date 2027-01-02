import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

typedef Conversation = ({
  int talkerId,
  String name,
  String? face,
  int? mid,
  bool isLive,
});

const whisperDetailTarget = SessionRoute<Conversation, void>(
  RouteId.whisperDetail,
);
