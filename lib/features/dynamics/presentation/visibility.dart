import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_session.dart';
import 'package:pilinarafuture/features/dynamics/data/feed_session.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

/// A failed anonymous read can have many causes. Only a business response
/// offers an appeal. Connection failures keep their original diagnostics.
Future<void> checkPostVisibility(
  NavigatorState navigator, {
  required Object? id,
  String? message,
  bool manual = false,
}) async {
  if (postId(id) == null || (!manual && !Pref.enableCreateDynAntifraud)) return;
  final feed = activeFeed;
  if (!manual) await Future<void>.delayed(const Duration(seconds: 5));
  if (!feed.current || !navigator.mounted) return;
  final result = await DynamicsHttp.dynamicDetail(id: id, clearCookie: true);
  if (!feed.current || !navigator.mounted) return;
  if (result.isSuccess) {
    SmartDialog.showToast(tr('utils.request_utils.showtoast_64555a15'));
    return;
  }
  if (result is! Failure || result.kind != FailureKind.business) {
    if (result is Failure && result.kind != FailureKind.cancelled) {
      SmartDialog.showToast(tr('utils.request_utils.selectiontext_de01261b'));
    }
    return;
  }
  final overlay = navigator.overlay;
  if (overlay == null || !overlay.mounted) return;
  await showDialog<void>(
    context: overlay.context,
    barrierDismissible: manual,
    builder: (context) {
      final colors = ColorScheme.of(context);
      return AlertDialog(
        scrollable: true,
        icon: Icon(Icons.info_outline_rounded, color: colors.primary),
        title: Text(tr('utils.request_utils.text_bf52b197').trim()),
        content: SelectionText(
          tr('utils.request_utils.selectiontext_de01261b') +
              (message == null
                  ? ''
                  : tr('utils.request_utils.selectiontext_2f06924e', [
                      message,
                    ])),
        ),
        actions: [
          TextButton(
            onPressed: () {
              finishRoute(context);
              Utils.copyText('https://www.bilibili.com/opus/$id');
              nav.open(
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
            onPressed: () => finishRoute(context),
            child: Text(tr('utils.request_utils.text_3fd47edc')),
          ),
        ],
      );
    },
  );
}
