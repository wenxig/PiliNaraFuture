import 'package:flutter/widgets.dart';
import 'package:pilinarafuture/common/app_motion.dart';

/// Key by the current cue so layout and playback updates do not replay entry.
class DanmakuEntrance extends StatelessWidget {
  const DanmakuEntrance({
    super.key,
    required this.child,
    this.origin = Alignment.center,
  });

  final Widget child;
  final Alignment origin;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduced ? AppMotion.instant : AppMotion.standard,
      curve: AppMotion.out,
      builder: (_, progress, child) => Opacity(
        opacity: progress,
        child: Transform.scale(
          alignment: origin,
          scale: reduced ? 1 : .94 + .06 * progress,
          transformHitTests: false,
          child: child,
        ),
      ),
      child: child,
    );
  }
}
