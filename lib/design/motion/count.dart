import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

class CountTransition extends StatelessWidget {
  const CountTransition({super.key, required this.child});
  final Widget child;

  static Widget _transition(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) {
            final slide =
                !MediaQuery.disableAnimationsOf(context) &&
                animation.status == AnimationStatus.forward;
            return FractionalTranslation(
              translation: Offset(0, slide ? 0.12 * (1 - animation.value) : 0),
              child: child,
            );
          },
        ),
      );
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.feedback,
    reverseDuration: AppMotion.instant,
    switchInCurve: AppMotion.out,
    switchOutCurve: AppMotion.out.flipped,
    transitionBuilder: _transition,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.center,
      children: [
        if (previous.isNotEmpty)
          IgnorePointer(child: ExcludeSemantics(child: previous.last)),
        ?current,
      ],
    ),
    child: child,
  );
}
