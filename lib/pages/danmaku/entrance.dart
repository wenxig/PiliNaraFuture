import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

/// Key by the current cue so layout and playback updates do not replay entry.
class DanmakuEntrance extends StatelessWidget {
  const DanmakuEntrance({
    super.key,
    required this.child,
    this.origin = Alignment.center,
    this.animation,
  });

  final Widget child;
  final Alignment origin;
  final Animation<double>? animation;

  @override
  Widget build(BuildContext context) {
    if (animation case final driver?) {
      return AnimatedBuilder(
        animation: driver,
        builder: (context, child) => frame(context, driver.value, child),
        child: child,
      );
    }
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reduced ? AppMotion.instant : AppMotion.standard,
      curve: AppMotion.out,
      builder: (_, progress, child) => frame(context, progress, child),
      child: child,
    );
  }

  Widget frame(BuildContext context, double progress, Widget? child) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Opacity(
      opacity: progress,
      child: Transform.scale(
        alignment: origin,
        scale: reduced ? 1 : .94 + .06 * progress,
        transformHitTests: false,
        child: child,
      ),
    );
  }
}

/// Keep each outgoing menu at its own position until its animation finishes.
class DanmakuMenuLayer extends StatelessWidget {
  const DanmakuMenuLayer({super.key, required this.menu});

  final Positioned? menu;

  static Widget _transition(Widget widget, Animation<double> animation) {
    final position = widget as Positioned;
    final menu = position.child as DanmakuEntrance;
    return Stack(
      children: [
        Positioned(
          top: position.top,
          right: position.right,
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, child) =>
                menu.frame(context, animation.value, child),
            child: menu.child,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) =>
      DanmakuTransition(transition: _transition, child: menu);
}

class DanmakuTransition extends StatelessWidget {
  const DanmakuTransition({
    super.key,
    required this.transition,
    required this.child,
  });
  final AnimatedSwitcherTransitionBuilder transition;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: reduced ? AppMotion.instant : AppMotion.standard,
      reverseDuration: reduced ? AppMotion.instant : AppMotion.press,
      switchInCurve: AppMotion.out,
      switchOutCurve: Curves.easeInOut,
      transitionBuilder: transition,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [
          for (final outgoing in previous)
            IgnorePointer(
              key: outgoing.key,
              child: ExcludeSemantics(child: ExcludeFocus(child: outgoing)),
            ),
          if (current != null)
            IgnorePointer(
              key: current.key,
              ignoring: false,
              child: ExcludeSemantics(
                excluding: false,
                child: ExcludeFocus(excluding: false, child: current),
              ),
            ),
        ],
      ),
      child: child,
    );
  }
}
