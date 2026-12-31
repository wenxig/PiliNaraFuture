import 'package:get/get.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/models_new/follow/data.dart';
import 'package:pilinarafuture/models_new/follow/list.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

abstract class FollowTypeController
    extends CommonListController<FollowData, FollowItemModel> {
  late final int mid;
  late final Signal<String?> name;

  Signal<int> total = signal(0);

  @override
  void onInit() {
    super.onInit();
    init();
  }

  void init() {
    final ownerMid = activeAccounts.main.mid;
    final Map? args = Get.arguments;
    mid = args?['mid'] ?? ownerMid;
    final String? name = args?['name'];
    this.name = Signal<String?>(name);
    if (name == null) {
      queryUserName();
    }
    queryData();
  }

  Future<void> queryUserName() async {
    final res = await MemberHttp.memberCardInfo(mid: mid);
    name.value = res.dataOrNull?.card?.name;
  }

  @override
  List<FollowItemModel>? getDataList(FollowData response) {
    total.value = response.total ?? 0;
    return response.list;
  }

  @override
  void checkIsEnd(int length) {
    if (length >= total.value) {
      isEnd = true;
    }
  }
}
