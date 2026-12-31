import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/search/presentation/results.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/history/data.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/pages/common/multi_select/base.dart';

class HistorySearchController
    extends SearchResults<HistoryData, HistoryItemModel>
    with MultiSelectMixin<HistoryItemModel>, DeleteItemMixin {
  @override
  Future<LoadingState<HistoryData>> customGetData() => UserHttp.searchHistory(
    pn: page,
    keyword: keyword,
    account: account,
  );

  @override
  List<HistoryItemModel>? getDataList(HistoryData response) {
    return response.list;
  }

  final account = activeAccounts.history;

  HistorySearchController(this.confirmDeletion);
  final Future<bool> Function() confirmDeletion;

  bool _deleting = false;

  Future<void> _remove(
    Set<HistoryItemModel> items, {
    required bool confirm,
  }) async {
    if (_deleting || items.isEmpty || disposed) return;
    _deleting = true;
    try {
      if (confirm && (!await confirmDeletion() || disposed)) return;
      final ids = items
          .map((item) => '${item.history.business}_${item.kid}')
          .join(',');
      if (confirm) {
        SmartDialog.showLoading(
          msg: tr('pages.history_search.controller.msg_7af78bc8'),
        );
      }
      final result = await UserHttp.delHistory(ids, account: account)
          .whenComplete(() {
            if (confirm) SmartDialog.dismiss();
          });
      if (disposed) return;
      if (result.isSuccess) {
        SmartDialog.showToast(
          tr('pages.history_search.controller.showtoast_077a6d37'),
        );
        await afterDelete(items);
      } else {
        result.toast();
      }
    } finally {
      _deleting = false;
    }
  }

  Future<void> onDelHistory(HistoryItemModel item) =>
      _remove({item}, confirm: false);

  @override
  Future<void> onRemove() => _remove(allChecked.toSet(), confirm: true);
}
