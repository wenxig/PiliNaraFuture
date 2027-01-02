import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/style.dart';

class ReplySortButton extends StatelessWidget {
  const ReplySortButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return TextButton(
      style: Style.buttonStyle.copyWith(
        backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerHigh),
        foregroundColor: WidgetStatePropertyAll(colors.onSurfaceVariant),
        padding: const WidgetStatePropertyAll(.symmetric(horizontal: 14)),
      ),
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: [
          const Icon(Icons.sort, size: 16),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: .w600),
            ),
          ),
        ],
      ),
    );
  }
}
