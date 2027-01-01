import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

class EntryFade extends StatelessWidget {
  const EntryFade({
    super.key,
    required this.child,
    this.duration = AppMotion.instant,
    this.placeholder,
  });
  final Widget child;

  /// The last still behind an incoming surface. Detached at full opacity.
  final Widget? placeholder;
  final Duration duration;
  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduced ? 1.0 : 0.0, end: 1.0),
      duration: reduced ? Duration.zero : duration,
      curve: AppMotion.out,
      builder: (context, value, child) {
        final opacity = reduced ? 1.0 : value;
        final content = Opacity(opacity: opacity, child: child);
        if (placeholder == null) return content;
        return Stack(
          fit: .passthrough,
          children: [
            if (opacity < 1)
              Positioned.fill(
                child: ExcludeSemantics(
                  child: IgnorePointer(child: placeholder),
                ),
              ),
            content,
          ],
        );
      },
      child: child,
    );
  }
}
