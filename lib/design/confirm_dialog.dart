import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';

Future<bool> showConfirmDialog({
  required BuildContext context,
  required Widget title,
  Widget? content,
  VoidCallback? onConfirm,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: title,
      content: content,
      actions: [
        TextButton(
          onPressed: () => finishDialog(context, false),
          child: Text(
            tr('common.widgets.dialog.dialog.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () => finishDialog(context, true),
          child: Text(tr('common.widgets.dialog.dialog.text_36f33ada')),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  onConfirm?.call();
  return true;
}

/// The dialog's own context identifies its navigator and route. An outgoing
/// dialog must not pop the route underneath on a second pointer event.
void finishDialog<T>(BuildContext context, [T? result]) {
  if (context.mounted && ModalRoute.isCurrentOf(context) == true) {
    Navigator.of(context).pop<T>(result);
  }
}
