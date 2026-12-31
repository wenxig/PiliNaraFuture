import 'package:pilinarafuture/pages/whisper_detail/view.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/routes/_session/whisper-detail/input.dart';

WhisperDetailPage whisperDetail(RouteInput input) =>
    WhisperDetailPage(input: whisperDetailTarget.read(input));
