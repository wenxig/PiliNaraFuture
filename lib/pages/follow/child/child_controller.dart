import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/follow.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models/common/follow_order_type.dart';
import 'package:pilinarafuture/models_new/follow/data.dart';
import 'package:pilinarafuture/models_new/follow/list.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class FollowChildController extends ListPageModel<FollowData, FollowItemModel> {
  FollowChildController({
    required this.mid,
    this.tagid,
    this.order,
    this.onTotal,
    this.loadSameFollow = false,
  });
  final ReadonlySignal<FollowOrderType>? order;
  final void Function(int?)? onTotal;
  final bool loadSameFollow;
  final int? tagid;
  final int mid;
  int? total;

  late final Signal<LoadingState<List<FollowItemModel>?>> sameState = signal(
    LoadingState<List<FollowItemModel>?>.loading(),
  );

  @override
  void initialize() {
    super.initialize();
    queryData();
    if (loadSameFollow) {
      _loadSameFollow();
    }
  }

  @override
  List<FollowItemModel>? getDataList(FollowData response) {
    total = response.total;
    return response.list;
  }

  @override
  void checkIsEnd(int length) {
    if (total != null && length >= total!) {
      isEnd = true;
    }
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<FollowData> response) {
    if (tagid == null && isRefresh) onTotal?.call(response.response.total);
    return false;
  }

  @override
  Future<LoadingState<FollowData>> customGetData() {
    if (tagid != null) {
      return MemberHttp.followUpGroup(
        mid: mid,
        tagid: tagid,
        pn: page,
        orderType: order?.peek().type ?? '',
      );
    }

    return FollowHttp.followings(
      vmid: mid,
      pn: page,
      orderType: order?.peek().type ?? '',
    );
  }

  Future<void> _loadSameFollow() async {
    final res = await UserHttp.sameFollowing(mid: mid);
    if (disposed) return;
    if (res case Success(:final response)) {
      sameState.value = Success(response.list);
    }
  }
}
