import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/utils.dart';

Future<void> showVisibilityResult(
  NavigatorState navigator, {
  required String title,
  required String message,
  required String? reference,
  required bool manual,
}) async {
  if (!navigator.mounted) return;
  final overlay = navigator.overlay;
  if (overlay == null || !overlay.mounted) return;
  await showAppDialog<void>(
    context: overlay.context,
    barrierDismissible: manual,
    builder: (context) {
      final colors = ColorScheme.of(context);
      return AlertDialog(
        scrollable: true,
        icon: Icon(Icons.info_outline_rounded, color: colors.primary),
        title: Text(title.trim()),
        content: SelectionText(message),
        actions: [
          TextButton(
            onPressed: () {
              dismissRoute(context);
              if (reference != null) Utils.copyText(reference);
              nav.open<void>(
                RouteId.webview,
                parameters: {
                  'url':
                      'https://www.bilibili.com/h5/comment/appeal?${webThemeQuery(colors.isDark)}',
                },
              );
            },
            child: Text(tr('utils.request_utils.text_559724a3')),
          ),
          TextButton(
            onPressed: () => dismissRoute(context),
            child: Text(tr('utils.request_utils.text_3fd47edc')),
          ),
        ],
      );
    },
  );
}
