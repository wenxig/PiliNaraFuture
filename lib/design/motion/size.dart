import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

/// Animate changes in intrinsic size. A zero-duration AnimatedSize can mark
/// itself dirty during layout, so bypass it when motion is disabled. Preserve
/// the child (including focus and in-progress edits) across live flag changes.
class MotionSize extends StatefulWidget {
  const MotionSize({
    super.key,
    required this.child,
    this.duration = AppMotion.standard,
    this.curve = AppMotion.out,
    this.alignment = Alignment.center,
  });

  final Widget child;
  final Duration duration;
  final Curve curve;
  final AlignmentGeometry alignment;

  @override
  State<MotionSize> createState() => _MotionSizeState();
}

class _MotionSizeState extends State<MotionSize> {
  final _content = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final child = KeyedSubtree(key: _content, child: widget.child);
    if (widget.duration == Duration.zero ||
        MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    return AnimatedSize(
      duration: widget.duration,
      alignment: widget.alignment,
      curve: widget.curve,
      child: child,
    );
  }
}
