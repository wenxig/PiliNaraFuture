import 'package:fixnum/fixnum.dart' show Int64;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/dynamic/v2.pb.dart'
    show LikeListReply, ModuleAuthor;
import 'package:pilinarafuture/grpc/dyn.dart';
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class DynLikeController
    extends CommonListController<LikeListReply, ModuleAuthor> {
  DynLikeController(this.id, {int count = -1}) : count = Signal<int>(count);
  final String id;

  Int64? _uidOffset;
  final Signal<int> count;

  @override
  List<ModuleAuthor>? getDataList(LikeListReply response) {
    count.value = response.totalCount.toInt();
    final list = response.list;
    _uidOffset = list.lastOrNull?.mid;
    if (!response.hasMore) {
      isEnd = true;
    }
    return list;
  }

  @override
  Future<LoadingState<LikeListReply>> customGetData() => DynGrpc.likeList(
    dynamicId: id,
    uidOffset: _uidOffset,
    page: page,
  );

  @override
  Future<void> onRefresh() {
    _uidOffset = null;
    return super.onRefresh();
  }
}
