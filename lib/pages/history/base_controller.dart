import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

class HistoryBaseController extends GetxController {
  Signal<bool> pauseStatus = signal(false);

  Signal<bool> enableMultiSelect = signal(false);
  Signal<int> checkedCount = signal(0);

  final account = activeAccounts.history;

  // 清空观看历史
  void onClearHistory(BuildContext context, VoidCallback onSuccess) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.history.base_controller.text_f56c6c82')),
        content: Text(tr('pages.history.base_controller.text_b794d2c1')),
        actions: [
          TextButton(
            onPressed: () => finishRoute(context),
            child: Text(
              tr('pages.history.base_controller.text_2cd0f3be'),
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () async {
              finishRoute(context);
              SmartDialog.showLoading(
                msg: tr('pages.history.base_controller.msg_7af78bc8'),
              );
              final res = await UserHttp.clearHistory(account: account);
              SmartDialog.dismiss();
              if (res.isSuccess) {
                SmartDialog.showToast(
                  tr('pages.history.base_controller.showtoast_2167d316'),
                );
                onSuccess();
              } else {
                res.toast();
              }
            },
            child: Text(tr('pages.history.base_controller.text_3c7a4fb3')),
          ),
        ],
      ),
    );
  }

  // 暂停观看历史
  void onPauseHistory(BuildContext context) {
    final pauseStatus = !this.pauseStatus.value;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.history.base_controller.text_f56c6c82')),
        content: Text(
          pauseStatus
              ? tr('pages.history.base_controller.text_2904c4b1')
              : tr('pages.history.base_controller.text_b1383248'),
        ),
        actions: [
          TextButton(
            onPressed: () => finishRoute(context),
            child: Text(
              tr('pages.history.base_controller.text_2cd0f3be'),
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () async {
              SmartDialog.showLoading(
                msg: tr('pages.history.base_controller.msg_7af78bc8'),
              );
              final res = await UserHttp.pauseHistory(
                pauseStatus,
                account: account,
              );
              SmartDialog.dismiss();
              if (res.isSuccess) {
                SmartDialog.showToast(
                  pauseStatus
                      ? tr('pages.history.base_controller.showtoast_a97d275c')
                      : tr('pages.history.base_controller.showtoast_c49c11ce'),
                );
                this.pauseStatus.value = pauseStatus;
                prefs.write(K.historyPause.to(pauseStatus));
              } else {
                res.toast();
              }
              if (context.mounted) finishRoute(context);
            },
            child: Text(
              pauseStatus
                  ? tr('pages.history.base_controller.text_18bdaa1f')
                  : tr('pages.history.base_controller.text_51e44d56'),
            ),
          ),
        ],
      ),
    );
  }
}
