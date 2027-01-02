import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

/// The same hidden fraction drives a bar and the space returned to its body.
class BarHideTransition extends StatelessWidget {
  const BarHideTransition({
    super.key,
    required this.shown,
    required this.builder,
  });

  final bool shown;
  final ValueWidgetBuilder<double> builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: shown ? 0.0 : 1.0),
    duration: AppMotion.duration(context, AppMotion.layout),
    curve: AppMotion.move,
    builder: builder,
  );
}

/// A scroll-driven bar keeps its natural layout while moving behind a clip.
/// Keep fields mounted so they retain drafts when they leave the viewport.
class SlidingBar extends StatelessWidget {
  const SlidingBar({
    super.key,
    required this.child,
    required this.hiddenFraction,
    this.slideUp = true,
    this.fade = false,
    this.interactive = true,
  });

  final Widget child;
  final double hiddenFraction;
  final bool slideUp;
  final bool fade;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final visible = 1.0 - hiddenFraction.clamp(0, 1);
    final exclude = visible == 0 || !interactive;
    return TickerMode(
      enabled: visible > 0,
      child: ExcludeFocus(
        excluding: exclude,
        child: ExcludeSemantics(
          excluding: exclude,
          child: IgnorePointer(
            ignoring: exclude,
            child: ClipRect(
              child: Align(
                alignment: slideUp ? Alignment.bottomLeft : Alignment.topLeft,
                heightFactor: visible,
                widthFactor: 1,
                child: fade ? Opacity(opacity: visible, child: child) : child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
