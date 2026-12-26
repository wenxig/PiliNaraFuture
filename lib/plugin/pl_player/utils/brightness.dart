import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';

/// 上滑一个播放器高度覆盖全量程。加偏移量让零亮度也能按指数提升。
double dragBrightness(double current, double upwardFraction) {
  const base = 16.0;
  const offset = 1 / (base - 1);
  return ((current + offset) * math.pow(base, upwardFraction) - offset).clamp(
    0.0,
    1.0,
  );
}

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
