import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

typedef ReplySubject = ({int oid, int replyType, String? heroTag});

const mainReplyTarget = SessionRoute<ReplySubject, void>(RouteId.mainReply);
