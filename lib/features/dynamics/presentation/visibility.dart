import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_session.dart';
import 'package:pilinarafuture/features/dynamics/data/feed_session.dart';
import 'package:pilinarafuture/features/sharing/presentation/visibility_result.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';

/// A failed anonymous read can have many causes. Only a business response
/// offers an appeal. Connection failures keep their original diagnostics.
Future<void> checkPostVisibility(
  NavigatorState navigator, {
  required Object? id,
  String? message,
  bool manual = false,
}) async {
  if (postId(id) == null ||
      (!manual && !prefs.read(K.enableCreateDynAntifraud))) {
    return;
  }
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
  await showVisibilityResult(
    navigator,
    title: tr('utils.request_utils.text_bf52b197'),
    manual: manual,
    message:
        tr('utils.request_utils.selectiontext_de01261b') +
        (message == null
            ? ''
            : tr('utils.request_utils.selectiontext_2f06924e', [message])),
    reference: 'https://www.bilibili.com/opus/$id',
  );
}
