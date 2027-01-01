import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/application/visibility.dart';
import 'package:pilinarafuture/features/replies/data/visibility.dart';
import 'package:pilinarafuture/features/sharing/presentation/visibility_result.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

Future<void> checkReplyVisibility(
  NavigatorState navigator, {
  required ReplyInfo replyInfo,
  required bool biliSendCommAntifraud,
  required String sourceId,
  required bool isManual,
}) async {
  final actor = activeAccounts.main;
  final oid = replyInfo.oid.toInt();
  final type = replyInfo.type.toInt();
  final id = replyInfo.id.toInt();
  final root = replyInfo.root.toInt();
  final message = replyInfo.content.message;
  if (PlatformUtils.isAndroid && biliSendCommAntifraud) {
    try {
      final cookie = actor.cookieJar
          .toJson()
          .entries
          .map((i) => '${i.key}=${i.value}')
          .join(';');
      PiliAndroidHelper.biliSendCommAntifraud(
        0,
        oid,
        type,
        id,
        root,
        replyInfo.parent.toInt(),
        replyInfo.ctime.toInt(),
        message,
        replyInfo.content.pictures.map((item) => item.toProto3Json()).toList(),
        sourceId,
        replyInfo.mid.toInt(),
        cookie,
      );
    } catch (_) {
      SmartDialog.showToast(tr('reply.visibilityUnknown'));
    }
    return;
  }
  bool current() => navigator.mounted && identical(actor, activeAccounts.main);
  if (!isManual) await Future<void>.delayed(const Duration(seconds: 8));
  if (!current()) return;
  final VisibilityEvidence result;
  try {
    result = await verifyReply(
      current: current,
      oid: oid,
      type: type,
      id: id,
      root: root,
    );
  } catch (_) {
    if (current()) SmartDialog.showToast(tr('reply.visibilityUnknown'));
    return;
  }
  if (!current()) return;
  switch (result) {
    case .cancelled:
      return;
    case .inconclusive:
      SmartDialog.showToast(tr('reply.visibilityUnknown'));
    case .direct when !isManual:
      SmartDialog.showNotify<void>(
        msg: tr('utils.reply_utils.showreplycheckresult_8f4f1d0f', [
          oid,
          id,
          type,
          message,
        ]),
        notifyType: .warning,
      );
    case .signedOnly || .missing:
      await showVisibilityResult(
        navigator,
        title: tr('utils.reply_utils.text_75d7b734'),
        message: result == VisibilityEvidence.signedOnly
            ? tr('utils.reply_utils.showreplycheckresult_ade1409e', [message])
            : tr('utils.reply_utils.showreplycheckresult_2988f4cc', [message]),
        reference: switch (type) {
          1 => IdUtils.av2bv(oid),
          17 => 'https://www.bilibili.com/opus/$oid',
          _ => null,
        },
        manual: isManual,
      );
    case .listed || .direct:
      SmartDialog.showToast(tr('utils.reply_utils.showtoast_f9dd7ef2'));
  }
}
