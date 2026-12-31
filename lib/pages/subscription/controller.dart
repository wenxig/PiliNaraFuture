import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/sub/sub/data.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class SubController extends CommonListController<SubData, SubItemModel> {
  late final account = activeAccounts.main;

  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  @override
  Future<void> queryData([bool isRefresh = true]) {
    if (!account.isLogin) {
      loadingState.value = Failure(
        tr('pages.subscription.controller.error_14a2c5dc'),
      );
      return Future.syncValue(null);
    }
    return super.queryData(isRefresh);
  }

  // 取消订阅
  void cancelSub(SubItemModel subFolderItem) {
    showDialog(
      context: Get.context!,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.subscription.controller.text_f56c6c82')),
        content: Text(tr('pages.subscription.controller.text_bdab0310')),
        actions: [
          TextButton(
            onPressed: () => finishRoute(context),
            child: Text(
              tr('pages.subscription.controller.text_2cd0f3be'),
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () async {
              final res = await FavHttp.cancelSub(
                id: subFolderItem.id!,
                type: subFolderItem.type!,
              );
              if (res.isSuccess) {
                loadingState
                  ..value.data!.remove(subFolderItem)
                  ..notifyMutation();
                SmartDialog.showToast(
                  tr('pages.subscription.controller.showtoast_a49d6164'),
                );
              } else {
                res.toast();
              }
              if (context.mounted) finishRoute(context);
            },
            child: Text(tr('pages.subscription.controller.text_fac2a67a')),
          ),
        ],
      ),
    );
  }

  @override
  List<SubItemModel>? getDataList(SubData response) {
    if (response.hasMore == false) {
      isEnd = true;
    }
    return response.list;
  }

  @override
  Future<LoadingState<SubData>> customGetData() =>
      UserHttp.userSubFolder(pn: page, ps: 20, mid: account.mid);
}
