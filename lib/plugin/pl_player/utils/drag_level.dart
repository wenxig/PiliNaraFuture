import 'dart:math' as math;

/// 偏移量使零值也能调高。由调用方限制上限，以便识别音量增强手势。
double _dragLevel(double current, double distance) {
  const base = 16.0;
  const offset = 1 / (base - 1);
  return (current + offset) * math.pow(base, distance) - offset;
}

double dragBrightness(double current, double upwardFraction) =>
    _dragLevel(current, upwardFraction).clamp(0.0, 1.0);

/// 上滑播放器高度的 40% 从静音调到 100%，增强区延续同一曲线。
double dragVolume(double current, double upwardFraction) =>
    _dragLevel(current, upwardFraction / 0.4);
