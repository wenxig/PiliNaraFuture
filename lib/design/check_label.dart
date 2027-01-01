import 'package:material_ui/material_ui.dart';

/// The parent owns the selection, including reset, pending and error states.
class CheckLabel extends StatelessWidget {
  const CheckLabel({
    super.key,
    required this.text,
    required this.onChanged,
    required this.selected,
  });

  final String text;
  final ValueChanged<bool>? onChanged;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final change = onChanged;
    return MergeSemantics(
      child: InkWell(
        onTap: change == null ? null : () => change(!selected),
        borderRadius: BorderRadius.circular(8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: selected,
              visualDensity: VisualDensity.compact,
              onChanged: change == null
                  ? null
                  : (value) => change(value == true),
            ),
            Flexible(
              child: Text(
                text,
                style: TextStyle(
                  color: selected ? ColorScheme.of(context).primary : null,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}
