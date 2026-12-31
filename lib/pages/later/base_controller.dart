import 'package:get/get.dart';

import 'package:pilinarafuture/models/common/later_view_type.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class LaterBaseController extends GetxController {
  Signal<bool> enableMultiSelect = signal(false);
  Signal<int> checkedCount = signal(0);

  ListSignal<int> counts = ListSignal(
    List.filled(LaterViewType.values.length, -1),
  );

  late double dx = 0;
  late final Signal<bool> isPlayAll = signal(Pref.enablePlayAll);

  void setIsPlayAll(bool isPlayAll) {
    if (this.isPlayAll.value == isPlayAll) return;
    this.isPlayAll.value = isPlayAll;
    prefs.write(K.enablePlayAll.to(isPlayAll));
  }
}
