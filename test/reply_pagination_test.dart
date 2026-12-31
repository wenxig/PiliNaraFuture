import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply, ReplyInfo;
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/pages/main_reply/controller.dart';

class _Controller extends MainReplyController {
  late MainListReply result;

  @override
  Future<LoadingState<MainListReply>> customGetData() async => Success(result);
}

void main() {
  test('置顶、页内和跨页重复保留首次出现的评论，重复页后可以继续加载和刷新', () async {
    final controller = _Controller();
    ReplyInfo reply(int id) => ReplyInfo(id: Int64(id));
    MainListReply batch(String offset, List<int> ids) => MainListReply()
      ..ensureSubjectControl().count = Int64(100)
      ..ensurePaginationReply().nextOffset = offset
      ..replies.addAll(ids.map(reply));
    List<ReplyInfo> rows() => controller.loadingState.value.data!;
    final pinned = reply(1);
    controller.result = batch('a', [2, 1, 2])..upTop = pinned;
    await controller.queryData();
    expect(rows().first, same(pinned));
    final original = rows().last;
    controller.result = batch('b', [1, 2]);
    await controller.onLoadMore();
    expect(controller.nextOffset, 'b');
    expect(controller.isEnd, isFalse);
    controller.result = batch('c', [2, 3, 3, 4]);
    await controller.onLoadMore();
    expect(rows().map((row) => row.id.toInt()), [1, 2, 3, 4]);
    expect(rows()[1], same(original));
    controller.result = batch('a', [2, 1]);
    await controller.onRefresh();
    expect(rows().map((row) => row.id.toInt()), [2, 1]);
    expect(rows().first, isNot(same(original)));
  });
}
