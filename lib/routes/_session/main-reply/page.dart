import 'package:pilinarafuture/pages/main_reply/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/main-reply/input.dart';

MainReplyPage mainReply(RouteInput input) =>
    MainReplyPage(input: mainReplyTarget.read(input));
