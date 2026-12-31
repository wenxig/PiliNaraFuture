import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pb.dart';
import 'package:pilinarafuture/grpc/im.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class WhisperBlockController
    extends
        CommonListController<KeywordBlockingListReply, KeywordBlockingItem> {
  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  Signal<int> count = signal(0);
  int? listLimit;
  int? charLimit;

  @override
  List<KeywordBlockingItem>? getDataList(KeywordBlockingListReply response) {
    count.value = response.items.length;
    listLimit = response.listLimit;
    charLimit = response.charLimit;
    return response.items;
  }

  @override
  Future<LoadingState<KeywordBlockingListReply>> customGetData() =>
      ImGrpc.keywordBlockingList();

  Future<void> onAdd(String keyword) async {
    final res = await ImGrpc.keywordBlockingAdd(keyword);
    if (res.isSuccess) {
      Get.back();
      loadingState
        ..value.data!.add(KeywordBlockingItem(keyword: keyword))
        ..notifyMutation();
      count.value += 1;
      SmartDialog.showToast(
        tr('pages.whisper_block.controller.showtoast_ee1a3c93'),
      );
    } else {
      res.toast();
    }
  }

  Future<void> onRemove(KeywordBlockingItem item) async {
    final res = await ImGrpc.keywordBlockingDelete(item.keyword);
    if (res.isSuccess) {
      loadingState
        ..value.data!.remove(item)
        ..notifyMutation();
      count.value -= 1;
      SmartDialog.showToast(
        tr('pages.whisper_block.controller.showtoast_5223f91b'),
      );
    } else {
      res.toast();
    }
  }
}
