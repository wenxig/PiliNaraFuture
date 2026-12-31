import 'package:pilinarafuture/pages/msg_feed_top/like_detail/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/msg-like-detail/input.dart';

LikeDetailPage msgLikeDetail(RouteInput input) =>
    LikeDetailPage(input: msgLikeDetailTarget.read(input));
