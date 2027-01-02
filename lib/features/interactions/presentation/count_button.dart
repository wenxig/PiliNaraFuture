import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/count.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

/// Keep the action's accessible name even when its visible label is a count.
class CountButton extends StatelessWidget {
  const CountButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.count,
    this.active = false,
    this.activeIcon,
    this.activeLabel,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final String? activeLabel;
  final VoidCallback? onPressed;
  final int? count;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = ColorScheme.of(context);
    final color = active ? theme.primary : theme.outline;
    final value = count;
    return Semantics(
      toggled: activeIcon == null ? null : active,
      child: TextButton.icon(
        style: TextButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.padded,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          foregroundColor: color,
        ),
        onPressed: onPressed,
        icon: Icon(
          active ? activeIcon ?? icon : icon,
          size: 16,
          semanticLabel: value == null
              ? null
              : active
              ? activeLabel ?? label
              : label,
        ),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: CountTransition(
            value: value ?? 0,
            label: value == null ? label : NumUtils.numFormat(value),
          ),
        ),
      ),
    );
  }
}
