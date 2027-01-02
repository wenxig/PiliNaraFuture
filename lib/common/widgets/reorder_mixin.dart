import 'package:material_ui/material_ui.dart';

mixin ReorderMixin<T extends StatefulWidget> on State<T> {
  /// The drag controls position. Only lift and elevation follow the route's
  /// reversible animation. With reduced motion the surface stays at full size.
  Widget proxyDecorator(Widget child, int index, Animation<double> animation) {
    final color = ColorScheme.of(context).onInverseSurface;
    if (MediaQuery.disableAnimationsOf(context)) {
      return ColoredBox(color: color, child: child);
    }
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (_, card) {
        final lift = Curves.easeOutCubic.transform(animation.value);
        return Transform.scale(
          scale: 1 + .018 * lift,
          child: Material(
            elevation: 6 * lift,
            color: color,
            borderRadius: BorderRadius.circular(12 * lift),
            child: card,
          ),
        );
      },
    );
  }
}
