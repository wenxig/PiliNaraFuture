import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/http/black.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/blacklist/data.dart';
import 'package:pilinarafuture/models_new/blacklist/list.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';

class BlackListController
    extends CommonListController<BlackListData, BlackListItem> {
  int? _total;

  @override
  void onInit() {
    super.onInit();
    if (activeAccounts.main.isLogin) {
      queryData();
    } else {
      loadingState.value = Failure(
        tr('pages.blacklist.controller.error_14a2c5dc'),
      );
    }
  }

  @override
  List<BlackListItem>? getDataList(BlackListData response) {
    _total = response.total;
    return response.list;
  }

  @override
  void checkIsEnd(int length) {
    if (_total != null && length >= _total!) {
      isEnd = true;
    }
  }

  Future<bool> onRemove(BuildContext context, String? name, int? mid) async {
    if (mid == null) return false;
    final confirm = await showConfirmDialog(
      context: context,
      title: Text(tr('pages.blacklist.controller.text_1b637609', [name])),
    );
    if (confirm) {
      final result = await VideoHttp.relationMod(mid: mid, act: 6, reSrc: 11);
      if (result.isSuccess) {
        if (isClosed) return true;
        final items = loadingState.value.dataOrNull;
        if (items == null) return true;
        items.removeWhere((item) => item.mid == mid);
        loadingState.notifyMutation();
        _total -= 1;
        SmartDialog.showToast(
          tr('pages.blacklist.controller.showtoast_1ca489cc'),
        );
        return true;
      }
    }
    return false;
  }

  @override
  Future<LoadingState<BlackListData>> customGetData() =>
      BlackHttp.blackList(pn: page);

  @override
  void onClose() {
    super.onClose();
    if (loadingState.value case Success(:final response?)) {
      people.mergeBlocked(response.map((e) => e.mid).whereType<int>());
    }
  }
}
