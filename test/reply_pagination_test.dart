import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/start.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply, ReplyInfo;
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/pages/main_reply/controller.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';

class _Controller extends MainReplyController {
  _Controller() : super((oid: 1, replyType: 1, playback: null));
  late MainListReply result;

  @override
  Future<LoadingState<MainListReply>> customGetData() async => Success(result);
}

class _Focused extends VideoReplyController {
  _Focused(ReplyStart start) : super(heroTag: 'offline', startAt: start);
  final highlights = <Int64>[];
  @override
  void onAnimRootReply(ReplyInfo rootReply) => highlights.add(rootReply.id);
}

void main() {
  test('each list consumes a reply anchor once without changing the route', () {
    const preview = VideoReplyPreview(text: 'hello');
    const original = {
      rootRpIdKey: '9223372036854775807',
      secondRpIdKey: '8',
      replyPreviewKey: preview,
    };
    final target = ReplyStart.from(original);
    expect(target.root, Int64.MAX_VALUE);
    expect(target.secondary, Int64(8));
    expect(target.preview, same(preview));
    for (final controller in [
      _Focused(target),
      _Focused(ReplyStart.from(original)),
    ]) {
      controller.customHandleResponse(true, Success(MainListReply()));
      expect(controller.highlights, isEmpty);
      for (var i = 0; i < 2; i++) {
        final page = MainListReply(replies: [ReplyInfo(id: Int64.MAX_VALUE)]);
        controller
          ..customHandleResponse(true, Success(page))
          ..clearTargetRootRpId();
      }
      expect(controller.highlights, [Int64.MAX_VALUE]);
      expect(controller.rootRpId, Int64.MAX_VALUE);
    }
    expect(original, hasLength(3));
  });

  test(
    'malformed anchors and unrelated arguments do not trigger navigation',
    () {
      expect(ReplyStart.from(null).root, isNull);
      expect(ReplyStart.from(4).root, isNull);
      final target = ReplyStart.from({
        rootRpIdKey: '9223372036854775808',
        secondRpIdKey: '-1',
        replyPreviewKey: 42,
      });
      expect(target.root, isNull);
      expect(target.secondary, isNull);
      expect(target.preview, isNull);
    },
  );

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
