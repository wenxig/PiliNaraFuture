import 'package:pilinarafuture/pages/setting/pages/loudness_setting.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/settings/settings.dart';

LoudnessSettingPage loudnessSetting(RouteInput _) => LoudnessSettingPage(
  settings: prefs,
  active: () {
    final current = PlPlayerController.instance;
    if (current == null || current.videoPlayerController == null) return null;
    return current.sound;
  },
);
