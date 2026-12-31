import 'package:fixnum/fixnum.dart' show Int64;

import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/session_route.dart';

const threadTarget = SessionRoute<ThreadInput, void>(RouteId.replyThread);

/// A thread entry keeps its playback and share capabilities strictly within
/// this visit. A deep link has identifiers only, so it fetches the root.
final class ThreadInput {
  const ThreadInput.link({
    required this.oid,
    required this.type,
    required this.rootId,
    this.rpId,
    this.uri,
  }) : root = null,
       playback = null,
       share = null,
       upMid = null,
       constrainWidth = true;
  ThreadInput.from(
    ReplyInfo reply, {
    required this.type,
    this.rpId,
    this.playback,
    this.share,
    this.upMid,
    this.constrainWidth = true,
  }) : oid = reply.oid.toInt(),
       rootId = reply.id,
       root = reply,
       uri = null;

  final int oid;
  final int type;
  final Int64 rootId;
  final Int64? rpId;
  final Uri? uri;
  final ReplyInfo? root;
  final ReplyPlayback? playback;
  final ReplyShare Function()? share;
  final Int64? upMid;
  final bool constrainWidth;
}
