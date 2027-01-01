import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

class EntryFade extends StatelessWidget {
  const EntryFade({
    super.key,
    required this.child,
    this.duration = AppMotion.instant,
  });
  final Widget child;
  final Duration duration;
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
      duration: reduced ? Duration.zero : duration,
      curve: AppMotion.out,
      builder: (context, value, child) =>
          Opacity(opacity: reduced ? 1 : value, child: child),
      child: child,
    );
  }
}
