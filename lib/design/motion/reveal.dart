import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/spring.dart';

/// Retain the subtree through a reversible exit, not the invisible hit target.
/// [child] may be a button with its own focus and semantics.
class Reveal extends StatelessWidget {
  const Reveal({
    super.key,
    required this.visible,
    required this.child,
    this.alignment = Alignment.center,
    this.beginScale = .9,
  });

  final bool visible;
  final Widget child;
  final Alignment alignment;
  final double beginScale;

  @override
  Widget build(BuildContext context) => SpringProgress(
    open: visible,
    builder: (context, progress) {
      final scale = Tween(begin: beginScale, end: 1.0).animate(progress);
      return AnimatedBuilder(
        animation: progress,
        builder: (_, child) =>
            !visible && progress.isDismissed ? const SizedBox.shrink() : child!,
        child: ExcludeFocus(
          excluding: !visible,
          child: ExcludeSemantics(
            excluding: !visible,
            child: IgnorePointer(
              ignoring: !visible,
              child: FadeTransition(
                opacity: progress,
                child: ScaleTransition(
                  alignment: alignment,
                  scale: scale,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
