import 'dart:math' as math;

/// 上滑一个播放器高度覆盖全量程。加偏移量让零亮度也能按指数提升。
double dragBrightness(double current, double upwardFraction) {
  const base = 16.0;
  const offset = 1 / (base - 1);
  return ((current + offset) * math.pow(base, upwardFraction) - offset).clamp(
    0.0,
    1.0,
  );
}
