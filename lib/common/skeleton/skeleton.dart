import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

class SkeletonScope extends StatefulWidget {
  const SkeletonScope({super.key, required this.child});
  final Widget child;
  @override
  State<SkeletonScope> createState() => _SkeletonScopeState();
}

class _SkeletonScopeState extends State<SkeletonScope>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController.unbounded(vsync: this);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(
        min: -.5,
        max: 1.5,
        period: const Duration(seconds: 1),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _SkeletonAnimation(animation: _controller.view, child: widget.child);
}

class _SkeletonAnimation extends InheritedWidget {
  const _SkeletonAnimation({required this.animation, required super.child});
  final Animation<double> animation;
  @override
  bool updateShouldNotify(_SkeletonAnimation oldWidget) =>
      animation != oldWidget.animation;
}

class Skeleton extends StatelessWidget {
  const Skeleton({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final animation = context
        .dependOnInheritedWidgetOfExactType<_SkeletonAnimation>()
        ?.animation;
    if (animation == null) return SkeletonScope(child: Skeleton(child: child));
    final matrix = Matrix4.identity();
    final color = ColorScheme.of(context).surface.withAlpha(10);
    final colors = [Colors.transparent, color, color, Colors.transparent];
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (Rect bounds) {
          final width = bounds.width;
          final height = bounds.height;
          matrix[12] = width * animation.value;
          return ui.Gradient.linear(
            Offset(0, 0.35 * height),
            Offset(width, 0.95 * height),
            colors,
            const [0.1, 0.3, 0.5, 0.7],
            TileMode.clamp,
            matrix.storage,
          );
        },
        child: child,
      ),
    );
  }
}
