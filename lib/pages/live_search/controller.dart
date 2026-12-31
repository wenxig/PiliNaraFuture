import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/models/common/live/live_search_type.dart';
import 'package:pilinarafuture/pages/live_search/child/controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class LiveSearchController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late final TabController tabController;
  final editingController = TextEditingController();
  final focusNode = FocusNode();

  final Signal<bool> hasData = signal(false);
  final ListSignal<int> counts = ListSignal(<int>[-1, -1]);

  late final roomCtr = Get.put(
    LiveSearchChildController(this, LiveSearchType.room),
    tag: Utils.generateRandomString(8),
  );
  late final userCtr = Get.put(
    LiveSearchChildController(this, LiveSearchType.user),
    tag: Utils.generateRandomString(8),
  );

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(vsync: this, length: 2);
  }

  void onClear() {
    if (editingController.value.text.isNotEmpty) {
      editingController.clear();
      counts.value = <int>[-1, -1];
      hasData.value = false;
      focusNode.requestFocus();
    } else {
      Get.back();
    }
  }

  String keyword = '';

  void submit() {
    if (editingController.text.isNotEmpty) {
      if (IdUtils.digitOnlyRegExp.hasMatch(editingController.text)) {
        PageUtils.toLiveRoom(int.parse(editingController.text));
      } else {
        keyword = editingController.text;
        hasData.value = true;
        roomCtr
          ..scrollController.jumpToTop()
          ..replaceQuery();
        userCtr
          ..scrollController.jumpToTop()
          ..replaceQuery();
      }
    }
  }

  @override
  void onClose() {
    editingController.dispose();
    focusNode.dispose();
    tabController.dispose();
    super.onClose();
  }
}
