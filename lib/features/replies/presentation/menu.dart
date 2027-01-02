import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/report.dart';
import 'package:pilinarafuture/design/action_sheet.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/replies/data/archive.dart';
import 'package:pilinarafuture/features/replies/data/commands.dart';
import 'package:pilinarafuture/features/replies/presentation/selection.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/utils.dart';

enum ReplyAction {
  archive,
  removeLocal,
  seed,
  remove,
  block,
  report,
  hide,
  pin,
  copy,
  select,
  poster,
  thread,
  check,
}

List<SheetChoice<ReplyAction>> replyActions({
  required ReplyInfo item,
  required Int64 actor,
  required Int64? author,
  required bool topLevel,
  required bool thread,
  required bool debugArchive,
  required ColorScheme colors,
}) {
  final owner = !actor.isZero && actor == author;
  return [
    if (debugArchive) ...[
      SheetChoice(
        ReplyAction.archive,
        tr('pages.video.reply.widgets.reply_item_grpc.text_e4f0eccb'),
        color: colors.primary,
      ),
      SheetChoice(
        ReplyAction.removeLocal,
        tr('pages.video.reply.widgets.reply_item_grpc.text_98a8075a'),
        color: colors.primary,
      ),
      SheetChoice(
        ReplyAction.seed,
        tr('pages.video.reply.widgets.reply_item_grpc.text_8f6b88d3'),
        color: colors.primary,
      ),
    ],
    if (owner || (!actor.isZero && actor == item.member.mid))
      SheetChoice(
        ReplyAction.remove,
        tr('pages.video.reply.widgets.reply_item_grpc.text_2f9daa82'),
        icon: Icons.delete_outlined,
        color: colors.error,
      ),
    if (actor.isZero)
      SheetChoice(
        ReplyAction.block,
        tr('pages.video.reply.widgets.reply_item_grpc.text_5e2a9472'),
        icon: Icons.error_outline,
        color: colors.error,
      )
    else
      SheetChoice(
        ReplyAction.report,
        tr('pages.video.reply.widgets.reply_item_grpc.text_d2433b5a'),
        icon: Icons.error_outline,
        color: colors.error,
      ),
    if (!item.member.mid.isZero)
      SheetChoice(
        ReplyAction.hide,
        tr('pages.video.reply.widgets.reply_item_grpc.text_50808ea5'),
        icon: Icons.person_off_outlined,
      ),
    if (topLevel && owner)
      SheetChoice(
        ReplyAction.pin,
        item.replyControl.isUpTop ? tr('action.unpin') : tr('action.pin'),
        icon: Icons.vertical_align_top,
      ),
    SheetChoice(
      ReplyAction.copy,
      tr('pages.video.reply.widgets.reply_item_grpc.text_75c39392'),
      icon: Icons.copy_all_outlined,
    ),
    SheetChoice(
      ReplyAction.select,
      tr('pages.video.reply.widgets.reply_item_grpc.text_4b54dc16'),
      icon: Icons.copy_outlined,
    ),
    SheetChoice(
      ReplyAction.poster,
      tr('pages.video.reply.widgets.reply_item_grpc.text_80c50b4a'),
      icon: Icons.save_alt,
    ),
    if (thread && item.id != item.root)
      SheetChoice(
        ReplyAction.thread,
        tr('pages.video.reply.widgets.reply_item_grpc.text_6051d2ee'),
        icon: Icons.save_alt,
      ),
    if (kDebugMode || item.mid == actor)
      SheetChoice(
        ReplyAction.check,
        tr('pages.video.reply.widgets.reply_item_grpc.text_91826d40'),
        icon: CustomIcons.shield_reply,
      ),
  ];
}

Future<void> showReplyActions(
  BuildContext context, {
  required ReplyInfo item,
  required Int64? author,
  required bool topLevel,
  required bool thread,
  required ValueChanged<bool> showPoster,
  required VoidCallback? onDelete,
  required ValueChanged<ReplyInfo>? onCheck,
  required ValueChanged<ReplyInfo>? onToggleTop,
}) async {
  final login = activeAccounts.main;
  final actor = Int64(login.mid);
  final colors = ColorScheme.of(context);
  final choice = await chooseAction(
    context,
    replyActions(
      item: item,
      actor: actor,
      author: author,
      topLevel: topLevel,
      thread: thread,
      debugArchive: kDebugMode && savedReplies.enabled,
      colors: colors,
    ),
  );
  bool current() => identical(login, activeAccounts.main);
  if (choice == null ||
      !current() ||
      !context.mounted ||
      ModalRoute.isCurrentOf(context) != true) {
    return;
  }
  void remove() {
    if (current()) onDelete?.call();
  }

  final message = item.content.message;
  switch (choice) {
    case ReplyAction.archive:
      await savedReplies.save(item, withChildren: false);
    case ReplyAction.removeLocal:
      await savedReplies.remove(item.id.toString());
      remove();
    case ReplyAction.seed:
      await savedReplies.seedCopies(item, count: 1000);
    case ReplyAction.remove:
      final accepted = await showConfirmDialog(
        context: context,
        title: Text(
          tr('pages.video.reply.widgets.reply_item_grpc.text_dd75eaf7'),
        ),
        content: SingleChildScrollView(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: tr(
                    'pages.video.reply.widgets.reply_item_grpc.text_1edb9531',
                  ),
                ),
                if (actor != item.member.mid) ...[
                  TextSpan(
                    text: '@${item.member.name}',
                    style: TextStyle(color: colors.primary),
                  ),
                  const TextSpan(text: ':\n'),
                ],
                TextSpan(text: message),
              ],
            ),
          ),
        ),
        confirmLabel: tr(
          'pages.video.reply.widgets.reply_item_grpc.text_fac2a67a',
        ),
      );
      if (!accepted ||
          !current() ||
          !context.mounted ||
          ModalRoute.isCurrentOf(context) != true) {
        return;
      }
      SmartDialog.showLoading<void>(
        msg: tr('pages.video.reply.widgets.reply_item_grpc.msg_4669785a'),
      );
      final LoadingState<void> result;
      try {
        result = await replyCommands.remove(
          type: item.type.toInt(),
          oid: item.oid.toInt(),
          rpid: item.id.toInt(),
        );
      } finally {
        SmartDialog.dismiss<void>(status: SmartStatus.loading);
      }
      if (!current()) return;
      if (result.isSuccess) {
        remove();
        SmartDialog.showToast(
          tr('pages.video.reply.widgets.reply_item_grpc.showtoast_5223f91b'),
        );
      } else {
        SmartDialog.showToast(
          tr('pages.video.reply.widgets.reply_item_grpc.showtoast_42120d52', [
            result,
          ]),
        );
      }
    case ReplyAction.block:
      if (await saveLocalChange(() => people.block(item.mid.toInt()))) {
        remove();
        SmartDialog.showToast(
          tr('pages.video.reply.widgets.reply_item_grpc.showtoast_e04041df'),
        );
      }
    case ReplyAction.report:
      final oid = item.oid;
      final rpid = item.id;
      await autoWrapReportDialog(
        context,
        ReportOptions.commentReport,
        (reasonType, reasonDesc, banUid) async {
          final result = await replyCommands.report(
            rpid: rpid,
            oid: oid,
            reasonType: reasonType,
            reasonDesc: reasonDesc,
            banUid: banUid,
          );
          if (result.isSuccess) remove();
          return result;
        },
        onRemove: remove,
        blockLocally: () => people.block(item.mid.toInt()),
        withContent: ReportOptions.withContentReply,
        contentRequired: ReportOptions.contentRequiredReply,
        reportUrl:
            'https://www.bilibili.com/h5/comment/report?oid=$oid&pageType=${item.type}&rpid=$rpid&platform=android&build=8430300&${webThemeQuery(colors.isDark)}',
      );
    case ReplyAction.hide:
      final mid = item.member.mid.toInt();
      final raw = item.member.name.trim();
      final name = raw.isEmpty ? 'UID:$mid' : raw;
      if (await saveLocalChange(() => people.hideReplies(mid, name))) {
        SmartDialog.showToast(
          tr('pages.video.reply.widgets.reply_item_grpc.showtoast_1affe740', [
            name,
          ]),
        );
      }
    case ReplyAction.pin:
      onToggleTop?.call(item);
    case ReplyAction.copy:
      Utils.copyText(message);
    case ReplyAction.select:
      showReplyCopyDialog(context, message, item.content.emotes);
    case ReplyAction.poster || ReplyAction.thread:
      showPoster(choice == ReplyAction.thread);
    case ReplyAction.check:
      onCheck?.call(item);
  }
}
