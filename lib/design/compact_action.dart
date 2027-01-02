import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/press.dart';

/// Transparent actions in dense, repeated rows. The caller supplies the
/// foreground and an ink surface. Keep the hit box stationary while pressed.
class CompactAction extends StatelessWidget {
  const CompactAction({
    super.key,
    required this.onPressed,
    required this.child,
    this.label,
    this.minimumWidth = 56,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final String? label;
  final double minimumWidth;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: label,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        canRequestFocus: enabled,
        child: PressFeedback(
          enabled: enabled,
          child: ConstrainedBox(
            // Same footprint as compact Material 3 text buttons with a
            // 36 dp row minimum. Tight parents still set the exact bounds.
            constraints: BoxConstraints(minWidth: minimumWidth, minHeight: 36),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: DefaultTextStyle(
                style: Theme.of(context).textTheme.labelLarge!,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
