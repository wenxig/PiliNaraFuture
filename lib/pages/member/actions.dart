import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/people/presentation/following.dart';
import 'package:pilinarafuture/features/people/presentation/remarks.dart';
import 'package:pilinarafuture/features/people/presentation/space.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/share_utils.dart';

enum _BlockScope { local, remote }

extension MemberActions on MemberController {
  String get remark => remarkOf(mid) ?? '';

  Future<void> editRemark(BuildContext context) async {
    var draft = remark;
    final confirmed = await showConfirmDialog(
      context: context,
      title: Text(tr('pages.member.controller.text_4e02726a')),
      confirmLabel: tr('pages.member.controller.text_fac2a67a'),
      content: TextFormField(
        initialValue: draft,
        onChanged: (value) => draft = value,
        minLines: 1,
        maxLines: 3,
        autofocus: true,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: tr('pages.member.controller.hinttext_53832250'),
          hintStyle: TextStyle(
            fontSize: 14,
            color: ColorScheme.of(context).outline,
          ),
        ),
      ),
    );
    if (!confirmed || !current || draft.trim() == remark) return;
    try {
      await people.setRemark(mid, draft);
      refreshRemarks();
    } catch (_) {
      if (current) SmartDialog.showToast(tr('people.saveFailed'));
    }
  }

  Future<void> blockUser(BuildContext context) async {
    if (!current) return;
    final blocked = relation.peek() == 128;
    final scope = account.isLogin
        ? await showAppDialog<_BlockScope>(
            context: context,
            builder: (dialog) => AlertDialog(
              title: Text(tr('pages.member.controller.text_f56c6c82')),
              content: Text(
                tr(
                  blocked
                      ? 'pages.member.controller.text_4996610f'
                      : 'pages.member.controller.text_4e90b656',
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => finishRoute(dialog, _BlockScope.local),
                  child: Text(tr('pages.member.controller.text_384a3e67')),
                ),
                TextButton(
                  onPressed: () => dismissRoute(dialog),
                  child: Text(
                    tr('pages.member.controller.text_2cd0f3be'),
                    style: TextStyle(color: ColorScheme.of(dialog).outline),
                  ),
                ),
                TextButton(
                  onPressed: () => finishRoute(dialog, _BlockScope.remote),
                  child: Text(tr('pages.member.controller.text_36f33ada')),
                ),
              ],
            ),
          )
        : _BlockScope.local;
    if (scope == null || !current) return;
    if (scope == _BlockScope.remote) {
      final result = await setBlocked(!blocked);
      if (current && !result.isSuccess) result.toast();
      return;
    }
    try {
      await people.block(mid);
      if (current) {
        SmartDialog.showToast(tr('pages.member.controller.showtoast_e04041df'));
      }
    } catch (_) {
      if (current) SmartDialog.showToast(tr('people.saveFailed'));
    }
  }

  void shareUser() => ShareUtils.shareText('https://space.bilibili.com/$mid');

  Future<void> onFollow(BuildContext context) async {
    if (!current) return;
    if (mid == account.mid) {
      nav.open<void>(RouteId.editProfile);
    } else if (relation.peek() == 128) {
      final result = await setBlocked(false);
      if (current && !result.isSuccess) result.toast();
    } else if (!account.isLogin) {
      SmartDialog.showToast(tr('pages.member.controller.showtoast_14a2c5dc'));
    } else {
      await editFollowing(
        context: context,
        mid: mid,
        session: relationships,
        isFollow: isFollow,
        onChanged: (status) => acceptRelation(status.displayAttribute),
      );
    }
  }

  Future<void> onRemoveFan() async {
    final result = await removeFan();
    if (!current) return;
    if (result.isSuccess) {
      SmartDialog.showToast(tr('pages.member.controller.showtoast_1ca489cc'));
    } else {
      result.toast();
    }
  }

  Future<void> vipExpAdd() async {
    final result = await claimExperience();
    if (!current) return;
    if (result.isSuccess) {
      SmartDialog.showToast(tr('pages.member.controller.showtoast_097c4d58'));
    } else {
      result.toast();
    }
  }
}
