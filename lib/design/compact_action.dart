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
    double this.minimumWidth = 56,
  }) : tooltip = null,
       iconSize = null;

  const CompactAction.icon({
    super.key,
    required this.onPressed,
    required String this.tooltip,
    required double this.iconSize,
    required this.child,
  }) : label = null,
       minimumWidth = 32;

  /// The parent supplies a fixed hit box and the child its own styling.
  const CompactAction.inSlot({
    super.key,
    required this.onPressed,
    required String this.label,
    required this.child,
  }) : tooltip = null,
       minimumWidth = null,
       iconSize = null;

  final VoidCallback? onPressed;
  final Widget child;
  final String? label;
  final String? tooltip;
  final double? iconSize;
  final double? minimumWidth;

  Widget _content(BuildContext context, bool enabled) {
    final width = minimumWidth;
    if (width == null) return child;
    final theme = Theme.of(context);
    final icon = iconSize != null;
    // The compact M3 icon has a 32 dp minimum and retains 8 dp of
    // horizontal padding. A padded tap target extends it to 40 dp.
    final extent = icon && theme.materialTapTargetSize == .padded
        ? 40.0
        : width;
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: extent,
        minHeight: icon ? extent : 36,
      ),
      child: Align(
        widthFactor: 1,
        heightFactor: 1,
        child: icon
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: IconTheme.merge(
                  data: IconThemeData(
                    size: iconSize,
                    color: enabled
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface.withValues(
                            alpha: .38,
                          ),
                  ),
                  child: child,
                ),
              )
            : DefaultTextStyle(
                style: theme.textTheme.labelLarge!,
                child: child,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final action = InkWell(
      customBorder: const StadiumBorder(),
      onTap: onPressed,
      canRequestFocus: enabled,
      child: PressFeedback(
        enabled: enabled,
        child: _content(context, enabled),
      ),
    );
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: label,
      child: tooltip == null
          ? action
          : Tooltip(message: tooltip, child: action),
    );
  }
}
