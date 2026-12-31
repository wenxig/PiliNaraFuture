import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/models_new/follow/data.dart';
import 'package:pilinarafuture/models_new/follow/list.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

abstract class FollowTypeController
    extends CommonListController<FollowData, FollowItemModel> {
  FollowTypeController(int? userId, String? userName)
    : mid = userId ?? activeAccounts.main.mid,
      isOwner = userId == null || userId == activeAccounts.main.mid,
      name = signal(userName);

  final int mid;
  final bool isOwner;
  final Signal<String?> name;
  final total = signal(0);
  bool get loadName => true;

  @override
  void onInit() {
    super.onInit();
    if (loadName && name.peek() == null) queryUserName();
    queryData();
  }

  Future<void> queryUserName() async {
    final res = await MemberHttp.memberCardInfo(mid: mid);
    if (!isClosed) name.value = res.dataOrNull?.card?.name;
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
