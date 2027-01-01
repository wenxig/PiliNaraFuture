import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/lists.dart';
import 'package:pilinarafuture/features/replies/application/start.dart';
import 'package:pilinarafuture/features/replies/application/tree.dart';
import 'package:pilinarafuture/features/replies/presentation/video.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply, ReplyInfo, DialogListReply;
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/pages/common/reply/reply_footer_mixin.dart';
import 'package:pilinarafuture/pages/main_reply/controller.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/pages/video/reply_reply/controller.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';

class _Controller extends MainReplyController {
  _Controller() : super((oid: 1, replyType: 1, playback: null));
  late MainListReply result;
  Failure? failure;
  int requests = 0;

  @override
  Future<LoadingState<MainListReply>> customGetData() async {
    requests++;
    return failure ?? Success(result);
  }
}

class _Footer extends StatefulWidget {
  const _Footer(this.controller);
  final _Controller controller;

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer>
    with ReplyFooterMixin<_Footer, MainListReply> {
  @override
  _Controller get controller => widget.controller;
  @override
  ColorScheme get colorScheme => Theme.of(context).colorScheme;
  @override
  Widget build(BuildContext context) => buildFooter();
}

class _Focused extends VideoReplyController {
  _Focused(ReplyStart start) : super(ClipDiscussion(1), startAt: start);
  final highlights = <Int64>[];
  @override
  void onAnimRootReply(ReplyInfo rootReply) => highlights.add(rootReply.id);
}

class _Source extends VideoDiscussion {
  @override
  int aid = 1;
  @override
  final sheetKey = ClipDiscussion(1).sheetKey;
}

class _Changing extends VideoReplyController {
  _Changing(super.discussion) : super(startAt: ReplyStart(root: Int64(32)));
  @override
  ReplySortType get prefSortType => .hot;
  final pending = <Completer<LoadingState<MainListReply>>>[];
  final requests = <(int, Int64?)>[];
  @override
  Future<LoadingState<MainListReply>> customGetData() {
    requests.add((oid, rootRpId));
    final gate = Completer<LoadingState<MainListReply>>();
    pending.add(gate);
    return gate.future;
  }

  void finish(int index) => pending[index].complete(
    Success(MainListReply(replies: [ReplyInfo(id: Int64(index + 1))])),
  );
}

class _Thread extends VideoReplyReplyController {
  _Thread()
    : super(
        hasRoot: true,
        id: null,
        oid: 4,
        rpid: Int64.ONE,
        dialog: null,
        replyType: 1,
      );

  int reads = 0;
  @override
  ReplySortType get prefSortType => .time;

  @override
  Future<LoadingState<ThreadPage>> customGetData() async {
    final page = DialogListReply(
      replies: [ReplyInfo(id: Int64(2 + reads++), parent: Int64.ONE)],
    );
    return Success(ThreadPage.dialog(page));
  }
}

void main() {
  test(
    'refresh discards old tree, gaps and focus even when showing the flat list',
    () async {
      final thread = _Thread()..start();
      addTearDown(thread.dispose);
      await thread.queryData();
      for (final treeMode in [false, true]) {
        final row = thread.loadingState.peek().dataOrNull!.single;
        final before = thread.reads;
        thread.removedReply[row.id] = row;
        thread.replyTree.value = ReplyTree.build(
          data: [row],
          removed: {},
          rootId: Int64.ONE,
        );
        thread.showReplyTree = treeMode;
        thread.jumpTarget.value = row;
        await thread.onRefresh();
        expect(thread.reads, before + 1);
        expect(thread.replyTree.peek(), isNull);
        expect(thread.jumpTarget.peek(), isNull);
        expect(thread.removedReply, isEmpty);
        expect(thread.showReplyTree, isFalse);
        expect(thread.loadingState.peek().dataOrNull!.single.id, isNot(row.id));
      }
    },
  );

  test('关闭楼中楼后立即可以重开，跨列表无需等待，失败或页面释放均不残留入口', () async {
    final first = _Changing(_Source())..start();
    final other = _Changing(_Source())..start();
    addTearDown(first.dispose);
    addTearDown(other.dispose);
    final gate = Completer<void>();
    var count = 0;
    Future<void>? open() {
      count++;
      return gate.future;
    }

    final shown = first.openThread(open);
    final duplicate = first.openThread(open);
    final concurrent = other.openThread(open);
    expect(count, 2);
    gate.complete();
    await Future.wait([shown, duplicate, concurrent]);
    await expectLater(
      first.openThread(() => throw StateError('route failed')),
      throwsStateError,
    );
    await first.openThread(() => null);
    await first.openThread(open);
    expect(count, 3);
    first.dispose();
    await first.openThread(open);
    expect(count, 3);
  });

  test('同一播放会话往返切集，旧请求不能覆盖当前评论或重复消费定位参数', () async {
    final source = _Source();
    final ctrl = _Changing(source)..start();
    addTearDown(ctrl.dispose);
    final first = ctrl.queryData();
    source.aid = 2;
    final second = ctrl.switchSubject();
    source.aid = 1;
    final third = ctrl.switchSubject();
    expect(ctrl.requests, [(1, Int64(32)), (2, null), (1, null)]);
    ctrl.finish(2);
    await third;
    ctrl
      ..finish(0)
      ..finish(1);
    await Future.wait([first, second]);
    expect(ctrl.loadingState.peek().dataOrNull!.single.id, Int64(3));
  });

  test('尚未访问评论页时切集保持惰性加载并清除旧定位', () async {
    final source = _Source();
    final ctrl = _Changing(source)..start();
    addTearDown(ctrl.dispose);
    source.aid = 4;
    await ctrl.switchSubject();
    expect(ctrl.requests, isEmpty);
    final first = ctrl.queryData();
    expect(ctrl.requests, [(4, null)]);
    ctrl.finish(0);
    await first;
    expect(ctrl.loadingState.peek().dataOrNull!.single.id, Int64.ONE);
  });

  test('删除按主题和评论 ID 匹配刷新后的行，重复回执不会扣减计数', () {
    ReplyInfo row(int id, {int subject = 1}) =>
        ReplyInfo(id: Int64(id), oid: Int64(subject), type: Int64.ONE);
    final old = row(9);
    final child = row(22);
    final current = row(9)
      ..count = Int64(2)
      ..replies.addAll([row(25), row(22)]);
    final rows = [row(9, subject: 2), row(0), current];
    final controller = _Controller()
      ..loadingState.value = Success(rows)
      ..count.value = 4
      ..onRemove(old, child)
      ..onRemove(old, child);
    expect(current.replies.single.id, Int64(25));
    expect(current.count, Int64.ONE);
    expect(controller.count.value, 3);
    controller
      ..onRemove(old, null)
      ..onRemove(old, null)
      ..onRemove(row(0), null);
    expect(rows.map((r) => r.oid), [Int64(2), Int64.ONE]);
    expect(controller.count.value, 2);
    controller
      ..count.value = -1
      ..onRemove(rows.last, null);
    expect(rows.single.oid, Int64(2));
    expect(controller.count.value, -1);
  });

  test('树中行被多次折叠后删除隐藏叶子，只有最近折叠层的数量变化', () {
    ReplyInfo row(int id, int parent) => ReplyInfo(
      id: Int64(id),
      parent: Int64(parent),
      dialog: Int64(2),
      root: Int64.ONE,
    );
    final rows = [row(2, 1), row(3, 2), row(4, 3), row(5, 2)];
    final tree = ReplyTree.build(
      data: rows,

      rootId: Int64.ONE,
      removed: {},
    );
    expect(tree.map((n) => n.reply.id.toInt()), [2, 3, 4, 5]);
    expect(tree.toggleCollapse(1), 1);
    expect(tree.toggleCollapse(0), 2);
    expect(tree.removeReply(rows[2]), isTrue);
    expect(tree.removeReply(rows[2]), isFalse);
    expect(tree[0].collapsed, 2);
    expect(tree.removeReply(rows[3]), isTrue);
    expect(tree[0].collapsed, 1);
    expect(tree.toggleCollapse(0), 1);
    expect(tree[1].collapsed, 0);
    expect(tree[1].isLeaf, isTrue);
    expect(tree.map((n) => n.reply.id.toInt()), [2, 3]);
    expect(tree.removeReply(rows.first), isTrue);
    expect(tree.first.reason, ReasonType.deleted);
    expect(tree.length, 2);
  });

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

  testWidgets('错误页脚不会在重建时重复请求，手动重试成功后回到末尾', (tester) async {
    final controller = _Controller()..failure = const Failure('offline');
    Widget page() => MaterialApp(home: Scaffold(body: _Footer(controller)));
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.refresh), findsOneWidget);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(controller.requests, 1);
    controller
      ..failure = null
      ..result = MainListReply(replies: [ReplyInfo(id: Int64(2))]);
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(controller.requests, 2);
    expect(controller.isEnd, isTrue);
    expect(find.byIcon(Icons.refresh), findsNothing);
  });
  test('分页失败保留已读行和游标，重试成功后撤下入口，取消不会出现错误', () async {
    final controller = _Controller();
    final first = ReplyInfo(id: Int64.ONE);
    controller.result = MainListReply(replies: [first])
      ..ensureSubjectControl().count = Int64(9)
      ..ensurePaginationReply().nextOffset = 'second';
    await controller.queryData();
    const failure = Failure('offline', kind: FailureKind.network);
    controller.failure = failure;
    await controller.onLoadMore();
    expect(controller.paginationError.peek(), same(failure));
    expect(controller.loadingState.peek().data!.single, same(first));
    expect(controller.nextOffset, 'second');
    expect(controller.isEnd, isFalse);
    controller
      ..failure = null
      ..result = (MainListReply(replies: [ReplyInfo(id: Int64(2))])
        ..ensureSubjectControl().count = Int64(9)
        ..ensurePaginationReply().nextOffset = 'third');
    await controller.onLoadMore();
    expect(controller.paginationError.peek(), isNull);
    expect(controller.loadingState.peek().data!.first, same(first));
    expect(controller.loadingState.peek().data!, hasLength(2));
    controller.failure = const Failure(null, kind: FailureKind.cancelled);
    await controller.onLoadMore();
    expect(controller.paginationError.peek(), isNull);
    expect(controller.nextOffset, 'third');
  });
  test('新发评论与翻页回执去重，已删除项直到刷新前不重新出现，本地零 ID 保留', () async {
    final controller = _Controller();
    ReplyInfo row(int id) => ReplyInfo(id: Int64(id));
    final first = row(5);
    controller.result = MainListReply(replies: [first])
      ..ensureSubjectControl().count = Int64(8)
      ..ensurePaginationReply().nextOffset = 'second';
    await controller.queryData();
    final posted = row(7);
    expect(controller.acceptPosted(posted), isTrue);
    controller.loadingState.peek().data!.add(posted);
    expect(controller.acceptPosted(row(7)), isFalse);
    expect(controller.count.peek(), 9);
    controller
      ..onRemove(first, null)
      ..result =
          (MainListReply(
              replies: [row(0), row(5), row(0), row(7), row(8)],
            )
            ..ensureSubjectControl().count = Int64(8)
            ..ensurePaginationReply().nextOffset = 'third');
    await controller.onLoadMore();
    expect(controller.loadingState.peek().data!.map((i) => i.id.toInt()), [
      7,
      0,
      0,
      8,
    ]);
    controller.result = MainListReply(replies: [row(5)]);
    await controller.onRefresh();
    expect(controller.loadingState.peek().data!.single.id, Int64(5));
  });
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
    await controller.onLoadMore();
    expect(controller.isEnd, isTrue);
    controller.result = batch('a', [2, 1]);
    await controller.onRefresh();
    expect(controller.isEnd, isFalse);
    expect(rows().map((row) => row.id.toInt()), [2, 1]);
    expect(rows().first, isNot(same(original)));
  });
}
