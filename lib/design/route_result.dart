import 'package:flutter/widgets.dart';

/// Finish only the route that issued the action. An outgoing route or a
/// delayed callback must never dismiss another page or dialog.
bool finishRoute<T>(BuildContext context, [T? result]) {
  if (!context.mounted || ModalRoute.isCurrentOf(context) != true) return false;
  Navigator.of(context).pop<T>(result);
  return true;
}
