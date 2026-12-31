import 'package:pilinarafuture/pages/danmaku_block/view.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/router/route_input.dart';

DanmakuBlockPage danmakuBlock(RouteInput input) =>
    DanmakuBlockPage(player: input.arguments as PlPlayerController?);
