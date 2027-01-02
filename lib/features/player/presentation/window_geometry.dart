import 'dart:math' show max, min;

import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/motion/spring.dart';

/// 小窗位置与双击缩放档位的会话级记忆(应用存活期内),视频/直播小窗共用。
/// 每次 startPip 都会重建 OverlayEntry 与窗体 State,不存这里的话
/// 新会话总是回到默认右下角。
class PipWindowMemory {
  PipWindowMemory._();

  /// 上次摆放的窗口左上角(全局坐标);恢复时按当前屏幕钳回界内
  static Offset? position;
  static double scale = 1.0;

  /// 小窗长/短边比例(所有设备档一致:200:112),竖屏上限换算用
  static const double pipAspectRatio = 200 / 112;

  /// 小窗默认长边基准(未乘缩放档位),按当前窗口短边分档:手机(短边<600)
  /// 维持现状 200、平板 260、大平板/桌面 300。取短边而非物理屏幕,桌面窗口
  /// 缩小 / 平板左右分屏时随之回落到较低档。长短边比保持 200:112(≈16:9),
  /// 双击缩放档位仍乘在此之上;极端窄窗口下的越界由窗体位置钳制兜底。
  static double basePipLong(Size screen) {
    final shortest = min(screen.width, screen.height);
    if (shortest < 600) return 200;
    if (shortest < 840) return 260;
    return 300;
  }

  static double basePipShort(Size screen) => basePipLong(screen) * 112 / 200;

  /// 连续缩放(捏合/滚轮)与双击档位共用的合法区间:下限保证长边 ≥140dp
  /// (控件可点)。上限按视频方向分流:
  /// - 横屏视频:长边 ≤ 0.95×屏幕短边(旋转安全,不随方向变化);
  /// - 竖屏视频:长边(高) ≤ factor×min(屏高, 屏宽×宽高比),其中 factor
  ///   在竖屏屏上取 0.8(竖屏小窗铺在竖屏上会占满屏宽,留边距不贴满),
  ///   横屏屏上取 0.95(竖屏小窗靠边放是自然组合,保持宽松上限)。
  /// 把 [scale] 钳入该区间返回;旋转后上限变小(竖屏屏拉大后转横屏)由
  /// 窗体 build 按新屏幕重新钳制自动缩小。
  static double clampScaleContinuous(
    double scale,
    Size screen, {
    required bool isVertical,
  }) {
    final base = basePipLong(screen);
    final minScale = 140 / base;
    final double maxScale =
        (isVertical
            ? min(screen.height, screen.width * pipAspectRatio) *
                  (screen.width < screen.height ? 0.8 : 0.95)
            : min(screen.width, screen.height) * 0.95) /
        base;
    if (maxScale <= minScale) return minScale;
    return scale.clamp(minScale, maxScale);
  }

  /// 计算小窗在 [screen] 下的实际显示尺寸与钳制后缩放比例（不修改 [scale]）。
  /// 窗体渲染与手势起点均使用该结果，避免临时窗口尺寸（如关闭系统 PiP 后的
  /// 退场/首帧、分屏、旋转）反写进意图缩放或会话记忆。
  static ({double scale, double width, double height}) resolveDisplayGeometry(
    double intentScale,
    Size screen, {
    required bool isVertical,
  }) {
    final baseLong = basePipLong(screen);
    final baseShort = basePipShort(screen);
    final dispScale = clampScaleContinuous(
      intentScale,
      screen,
      isVertical: isVertical,
    );
    return (
      scale: dispScale,
      width: (isVertical ? baseShort : baseLong) * dispScale,
      height: (isVertical ? baseLong : baseShort) * dispScale,
    );
  }
}

/// The video texture keeps its last committed extent through a gesture.
/// Only the outer transform follows the pointer or spring.
final class PipWindowGeometry extends ChangeNotifier {
  PipWindowGeometry({required TickerProvider vsync, required this.onResize})
    : _spring = AnimationController.unbounded(vsync: vsync) {
    _spring.addListener(_step);
  }

  final AnimationController _spring;
  final VoidCallback onResize;
  Rect rect = Rect.zero;
  Size texture = Size.zero;
  Size _screen = Size.zero;
  bool _vertical = false;
  bool _reduced = false;
  Rect _from = Rect.zero, _target = Rect.zero;
  Offset _anchor = const Offset(.5, .5);
  double _start = 1;

  double get _base => PipWindowMemory.basePipLong(_screen);
  double get _scale => rect.longestSide / _base;

  /// Recompute from intent on rotation and native PiP resize. The temporary
  /// display clamp must never overwrite a user's preferred position/scale.
  void configure(Size screen, {required bool vertical, required bool reduced}) {
    final changed =
        _screen != screen || vertical != _vertical || texture == Size.zero;
    final finish = reduced && !_reduced && _spring.isAnimating;
    _reduced = reduced;
    if (!changed && !finish) return;
    _interrupt();
    _screen = screen;
    _vertical = vertical;
    final size = _extent(PipWindowMemory.scale);
    final position =
        PipWindowMemory.position ??
        Offset(
          screen.width - size.width - 16,
          screen.height - size.height - 100,
        );
    rect = _clamp(position & size);
    texture = rect.size;
  }

  Size _extent(double scale) {
    final size = PipWindowMemory.resolveDisplayGeometry(
      scale,
      _screen,
      isVertical: _vertical,
    );
    return Size(size.width, size.height);
  }

  Rect _clamp(Rect value) =>
      Offset(
        value.left.clamp(0.0, max(0.0, _screen.width - value.width)),
        value.top.clamp(0.0, max(0.0, _screen.height - value.height)),
      ) &
      value.size;

  void _interrupt() {
    _spring.stop();
  }

  void _remember(Rect next) {
    PipWindowMemory.position = next.topLeft;
    PipWindowMemory.scale = next.longestSide / _base;
  }

  void _commit() {
    if ((texture.width - rect.width).abs() < .001 &&
        (texture.height - rect.height).abs() < .001) {
      return;
    }
    texture = rect.size;
    onResize();
  }

  void _step() {
    rect = _clamp(Rect.lerp(_from, _target, _spring.value)!);
    if (_spring.isCompleted || !_spring.isAnimating) {
      rect = _target;
      _commit();
    }
    notifyListeners();
  }

  void _settle(Rect destination, {Offset velocity = Offset.zero}) {
    _interrupt();
    _remember(destination);
    if (_reduced || rect == destination) {
      rect = destination;
      _commit();
      notifyListeners();
      return;
    }
    final delta = destination.topLeft - rect.topLeft;
    final projected = delta.distanceSquared < 1
        ? 0.0
        : ((velocity.dx * delta.dx + velocity.dy * delta.dy) /
                  delta.distanceSquared)
              .clamp(-8.0, 22.0);
    _from = rect;
    _target = destination;
    _spring.animateWith(disclosureSpring(0, projected, true));
  }

  Rect _zoom(double scale, Offset anchor) {
    final size = _extent(scale);
    final offset = Offset(
      rect.left + (rect.width - size.width) * anchor.dx,
      rect.top + (rect.height - size.height) * anchor.dy,
    );
    return _clamp(offset & size);
  }

  void toggle() {
    final scale = _scale;
    final next = scale < 1.1
        ? 1.5
        : scale < 1.6
        ? 2.0
        : 1.0;
    final anchor = Offset(
      rect.left <= _screen.width - rect.right ? 0 : 1,
      rect.top <= _screen.height - rect.bottom ? 0 : 1,
    );
    final target = _zoom(next, anchor);
    _settle(
      (target.longestSide - rect.longestSide).abs() < _base * .05
          ? _zoom(1, anchor)
          : target,
    );
  }

  void wheel(double dy) {
    if (dy == 0) return;
    _interrupt();
    rect = _zoom(_scale * (dy < 0 ? 1.1 : 1 / 1.1), const Offset(.5, .5));
    _remember(rect);
    notifyListeners();
    _commit();
  }

  void grab(Offset focalPoint) {
    _interrupt();
    _start = _scale;
    _anchor = Offset(
      (focalPoint.dx / rect.width).clamp(0.0, 1.0),
      (focalPoint.dy / rect.height).clamp(0.0, 1.0),
    );
  }

  void move(Offset delta, double scale) {
    rect = rect.shift(delta);
    rect = scale == 1.0 && (_scale - _start).abs() < .0001
        ? _clamp(rect)
        : _zoom(_start * scale, _anchor);
    _remember(rect);
    notifyListeners();
  }

  // Free placement remains possible in the middle. Near an edge, use the
  // component of release velocity towards that edge to decide whether to dock.
  void release(Offset velocity) {
    double dock(double x, double extent, double speed) {
      if (extent < 32) return x;
      if (x < 24 && speed <= 0) return 8;
      if (extent - x < 24 && speed >= 0) return extent - 8;
      return x;
    }

    final position = Offset(
      dock(rect.left, _screen.width - rect.width, velocity.dx),
      dock(rect.top, _screen.height - rect.height, velocity.dy),
    );
    _settle(position & rect.size, velocity: velocity);
  }

  @override
  void dispose() {
    _spring.dispose();
    super.dispose();
  }
}
