import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';

Future<bool> showConfirmDialog({
  required BuildContext context,
  required Widget title,
  Widget? content,
  String? cancelLabel,
  String? confirmLabel,
  VoidCallback? onConfirm,
}) async {
  final confirmed = await showAppDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: title,
      content: content,
      actions: [
        TextButton(
          onPressed: () => finishRoute(context, false),
          child: Text(
            cancelLabel ?? tr('common.widgets.dialog.dialog.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () => finishRoute(context, true),
          child: Text(
            confirmLabel ?? tr('common.widgets.dialog.dialog.text_36f33ada'),
          ),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  onConfirm?.call();
  return true;
}
