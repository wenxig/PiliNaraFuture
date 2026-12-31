import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/history/data.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/models_new/history/tab.dart';
import 'package:pilinarafuture/pages/common/multi_select/multi_select_controller.dart';
import 'package:pilinarafuture/pages/history/base_controller.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class HistoryController
    extends MultiSelectController<HistoryData, HistoryItemModel>
    with GetSingleTickerProviderStateMixin {
  HistoryController(this.type);

  late final baseCtr = Get.put(HistoryBaseController());

  Account get account => baseCtr.account;

  final String? type;
  TabController? tabController;
  late ListSignal<HistoryTab> tabs = ListSignal(<HistoryTab>[]);

  int? max;
  int? viewAt;

  @override
  Signal<int> get rxCount => baseCtr.checkedCount;

  @override
  Signal<bool> get enableMultiSelect => baseCtr.enableMultiSelect;

  @override
  void onInit() {
    super.onInit();
    historyStatus();
    queryData();
  }

  @override
  Future<void> onRefresh() {
    max = null;
    viewAt = null;
    return super.onRefresh();
  }

  @override
  List<HistoryItemModel>? getDataList(HistoryData response) {
    return response.list;
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<HistoryData> response) {
    final data = response.response;
    final last = data.list?.lastOrNull;
    if (last == null) {
      isEnd = true;
      max = viewAt = null;
    } else {
      isEnd = false;
      max = last.history.oid;
      viewAt = last.viewAt;
    }

    if (isRefresh && type == null) {
      final tab = data.tab;
      if (tabs.isEmpty && tab != null && tab.isNotEmpty) {
        tabs.value = tab;
        tabController = TabController(length: tab.length + 1, vsync: this);
      }
    }

    return false;
  }

  // 观看历史暂停状态
  Future<void> historyStatus() async {
    final res = await UserHttp.historyStatus(account: account);
    if (res case Success(:final response)) {
      baseCtr.pauseStatus.value = response;
      prefs.write(K.historyPause.to(response));
    } else {
      res.toast();
    }
  }

  // 删除某条历史记录
  void delHistory(HistoryItemModel item) {
    _onDelete({item});
  }

  // 删除已看历史记录
  void onDelViewedHistory() {
    final viewedList = loadingState.value.dataOrNull
        ?.where((e) => e.progress == -1)
        .toSet();
    if (viewedList != null && viewedList.isNotEmpty) {
      _onDelete(viewedList);
    } else {
      SmartDialog.showToast(tr('pages.history.controller.showtoast_f097a02d'));
    }
  }

  Future<void> _onDelete(Set<HistoryItemModel> removeList) async {
    SmartDialog.showLoading(msg: tr('pages.history.controller.msg_7af78bc8'));
    final res = await UserHttp.delHistory(
      removeList
          .map((item) => '${item.history.business}_${item.kid}')
          .join(','),
      account: account,
    );
    SmartDialog.dismiss();
    if (res.isSuccess) {
      afterDelete(removeList);
      SmartDialog.showToast(tr('pages.history.controller.showtoast_077a6d37'));
    } else {
      res.toast();
    }
  }

  // 删除选中的记录
  @override
  void onRemove() {
    showConfirmDialog(
      context: Get.context!,
      title: Text(tr('pages.history.controller.text_f56c6c82')),
      content: Text(tr('pages.history.controller.text_86569071')),
      onConfirm: () => _onDelete(allChecked.toSet()),
    );
  }

  @override
  Future<LoadingState<HistoryData>> customGetData() => UserHttp.historyList(
    type: type ?? 'all',
    max: max,
    viewAt: viewAt,
    account: account,
  );

  @override
  void onClose() {
    tabController?.dispose();
    super.onClose();
  }

  @override
  Future<void> onReload() {
    scrollController.jumpToTop();
    return super.onReload();
  }
}
