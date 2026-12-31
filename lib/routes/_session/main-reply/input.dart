import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

typedef ReplySubject = ({int oid, int replyType, ReplyPlayback? playback});

const mainReplyTarget = SessionRoute<ReplySubject, void>(RouteId.mainReply);
