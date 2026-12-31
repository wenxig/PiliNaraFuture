import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/dynamic/v2.pb.dart'
    show RepostListRsp, DynamicItem;
import 'package:pilinarafuture/grpc/dyn.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class DynRepostController extends ListPageModel<RepostListRsp, DynamicItem> {
  DynRepostController(this.id, {int count = -1}) : count = Signal<int>(count);
  final String id;

  String? _offset;
  final Signal<int> count;

  @override
  List<DynamicItem>? getDataList(RepostListRsp response) {
    _offset = response.offset;
    count.value = response.totalCount.toInt();
    if (!response.hasMore) {
      isEnd = true;
    }
    return response.list;
  }

  @override
  Future<LoadingState<RepostListRsp>> customGetData() =>
      DynGrpc.repostList(dynamicId: id, offset: _offset);

  @override
  Future<void> onRefresh() {
    _offset = null;
    return super.onRefresh();
  }
}
