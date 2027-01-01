import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/press.dart';

/// For custom tap targets without Material ink. GestureDetector still owns
/// gesture arbitration, hit regions, long presses and secondary clicks.
class PressTarget extends StatelessWidget {
  const PressTarget({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.onLongPressStart,
    this.onSecondaryTapUp,
    this.label,
    this.onSecondaryTap,
    this.behavior = HitTestBehavior.deferToChild,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final GestureLongPressStartCallback? onLongPressStart;
  final GestureTapUpCallback? onSecondaryTapUp;
  final String? label;
  final VoidCallback? onSecondaryTap;
  final HitTestBehavior behavior;

  @override
  Widget build(BuildContext context) {
    final tap = onTap;
    final enabled =
        tap != null || onLongPress != null || onLongPressStart != null;
    final interactive =
        enabled || onSecondaryTap != null || onSecondaryTapUp != null;
    final target = GestureDetector(
      behavior: behavior,
      onTap: tap,
      onLongPress: onLongPress,
      onLongPressStart: onLongPressStart,
      onSecondaryTapUp: onSecondaryTapUp,
      onSecondaryTap: onSecondaryTap,
      child: PressFeedback(
        enabled: enabled,
        behavior: behavior,
        dimWhenReduced: true,
        child: child,
      ),
    );
    return Semantics(
      button: true,
      label: label,
      enabled: interactive,
      child: MouseRegion(
        cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
        hitTestBehavior: behavior,
        child: Actions(
          actions: {
            if (tap != null) ...{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (_) => tap(),
              ),
              ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
                onInvoke: (_) => tap(),
              ),
            },
          },
          child: Focus(
            canRequestFocus: tap != null,
            child: Builder(
              builder: (context) => CustomPaint(
                foregroundPainter: Focus.of(context).hasPrimaryFocus
                    ? _FocusRing(ColorScheme.of(context).primary)
                    : null,
                child: target,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _FocusRing extends CustomPainter {
  const _FocusRing(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 2) return;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(1),
        const Radius.circular(8),
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_FocusRing oldDelegate) => oldDelegate.color != color;
}
