import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/settings/settings.dart';

abstract final class ShortsGate {
  static bool get autoEnabled => prefs.read(K.autoShortsMode);
  static Future<void> setAutoEnabled(bool value) =>
      prefs.write(K.autoShortsMode.to(value));
  static ShortsBackgroundMode get backgroundMode =>
      prefs.read(K.shortsBackgroundMode);
  static Future<void> setBackgroundMode(ShortsBackgroundMode value) =>
      prefs.write(K.shortsBackgroundMode.to(value));
}
