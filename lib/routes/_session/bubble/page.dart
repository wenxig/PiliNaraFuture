import 'package:pilinarafuture/pages/bubble/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/bubble/input.dart';

BubblePage bubble(RouteInput input) =>
    BubblePage(input: bubbleTarget.read(input));
