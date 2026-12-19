import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class HistoryBaseController extends GetxController {
  RxBool pauseStatus = false.obs;

  RxBool enableMultiSelect = false.obs;
  RxInt checkedCount = 0.obs;

  final account = Accounts.history;

  // 清空观看历史
  void onClearHistory(BuildContext context, VoidCallback onSuccess) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.history.base_controller.text_f56c6c82')),
        content: Text(tr('pages.history.base_controller.text_b794d2c1')),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text(
              tr('pages.history.base_controller.text_2cd0f3be'),
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () async {
              Get.back();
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
            onPressed: Get.back,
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
                GStorage.localCache.put(
                  LocalCacheKey.historyPause,
                  pauseStatus,
                );
              } else {
                res.toast();
              }
              Get.back();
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
