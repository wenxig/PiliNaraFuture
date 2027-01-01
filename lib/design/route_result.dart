import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/motion/panel.dart';

/// Dismiss a page or overlay that has no result.
bool dismissRoute(BuildContext context) => finishRoute<void>(context, null);

/// Finish only the route that issued the action. An outgoing route or a
/// delayed callback must never dismiss another page or dialog.
bool finishRoute<T>(BuildContext context, T? result) {
  if (!context.mounted || ModalRoute.isCurrentOf(context) != true) return false;
  if (result == null) {
    final panel = context.findAncestorStateOfType<MotionPanelState>();
    if (panel != null &&
        ModalRoute.of(panel.context) == ModalRoute.of(context)) {
      return panel.requestClose();
    }
  }
  Navigator.of(context).pop<T>(result);
  return true;
}
