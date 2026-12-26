import 'package:flutter/foundation.dart';
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';

Future<bool> applyPlayerBrightness(
  ScreenBrightnessPlatform platform,
  double value, {
  required bool android,
  required bool system,
}) async {
  Future<bool> write(Future<void> Function(double) setter) async {
    try {
      await setter(value);
      return true;
    } catch (error) {
      debugPrint('播放器亮度调整失败 $error');
      return false;
    }
  }

  // Android 自动亮度可能覆盖系统设置，播放窗口需要直接更新。
  final results = await Future.wait([
    if (android) write(platform.setApplicationScreenBrightness),
    if (system) write(platform.setSystemScreenBrightness),
  ]);
  return results.contains(true);
}
