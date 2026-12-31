import 'package:pilinarafuture/pages/audio/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/audio/input.dart';

AudioPage audio(RouteInput input) => AudioPage(input: audioTarget.read(input));
