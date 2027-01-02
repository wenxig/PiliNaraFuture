import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/segments/application/reupload.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// The request and its progress indicator are owned by this dialog. A late
/// lookup must never dismiss another overlay or start a submission by itself.
Future<void> offerReupload(
  BuildContext context, {
  required Reupload offer,
  required String id,
  required bool Function() current,
  required VoidCallback open,
}) async {
  bool active() => current() && offer.active();
  if (!active()) return;

  late final lookup = Future.sync(offer.lookup);
  final bind = await showAppDialog<bool>(
    context: context,
    builder: (context) => FutureBuilder(
      future: lookup,
      builder: (context, snapshot) {
        final waiting = snapshot.connectionState != ConnectionState.done;
        final status = snapshot.data;
        final linked = status?.dataOrNull == id;
        final failed =
            status is! Success && !(status is Failure && status.code == 404);
        return AlertDialog(
          scrollable: true,
          title: Text(tr('reupload.title')),
          content: waiting
              ? const LinearProgressIndicator()
              : Text(
                  tr(
                    linked
                        ? 'reupload.connected'
                        : failed
                        ? 'reupload.unknown'
                        : 'reupload.question',
                    [id],
                  ),
                ),
          actions: [
            TextButton(
              onPressed: () => finishRoute<bool>(context, false),
              child: Text(tr('reupload.open')),
            ),
            if (!waiting && !linked)
              FilledButton(
                onPressed: () => finishRoute<bool>(context, true),
                child: Text(tr('reupload.bind')),
              ),
          ],
        );
      },
    ),
  );

  if (bind == null ||
      !active() ||
      !context.mounted ||
      ModalRoute.isCurrentOf(context) == false) {
    return;
  }
  if (!bind) {
    open();
    return;
  }
  String message;
  try {
    final result = await offer.submit(id);
    message = result.isSuccess
        ? tr('reupload.success')
        : tr('reupload.error', [result]);
  } catch (_) {
    message = tr('reupload.interrupted');
  }
  if (active() && context.mounted && ModalRoute.isCurrentOf(context) != false) {
    SmartDialog.showToast(message);
  }
}
