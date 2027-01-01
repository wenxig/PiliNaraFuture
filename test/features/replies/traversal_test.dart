import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/lists.dart';
import 'package:pilinarafuture/features/replies/application/traversal.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/pages/video/reply_reply/controller.dart';

final class _Page extends VideoReplyReplyController {
  _Page()
    : super(
        hasRoot: false,
        id: null,
        oid: 1,
        rpid: Int64(2),
        dialog: null,
        replyType: 1,
      );
  final requests = <Completer<LoadingState<ThreadPage>>>[];
  int trees = 0;
  @override
  ReplySortType get prefSortType => .hot;
  @override
  void buildTree() {
    trees++;
  }

  @override
  Future<LoadingState<ThreadPage>> customGetData() {
    final c = Completer<LoadingState<ThreadPage>>();
    requests.add(c);
    return c.future;
  }

  void finish(int index, String offset, [int? id]) {
    final root = ReplyInfo(
      id: rpid,
      count: Int64(10),
      replies: [if (id != null) ReplyInfo(id: Int64(id))],
    );
    final data = DetailListReply(root: root)
      ..ensurePaginationReply().nextOffset = offset;
    requests[index].complete(Success(ThreadPage.detail(data)));
  }
}

void main() {
  testWidgets(
    'empty filtered pages advance, failure stops, user can resume without duplicating requests',
    (tester) async {
      final page = _Page()
        ..start()
        ..finish(0, 'first', 3);
      addTearDown(page.dispose);
      await tester.pump();
      expect(page.progress.peek(), .1);
      final initial = page.nextReplyRound();
      expect(page.onLoadMore(), same(initial));
      page.finish(1, 'second');
      await initial;
      expect(page.inFetchReply, isTrue);
      await tester.pump(const Duration(milliseconds: 299));
      expect(page.requests, hasLength(2));
      await tester.pump(const Duration(milliseconds: 1));
      expect(page.requests, hasLength(3));
      page.requests.last.complete(const Failure('offline'));
      await tester.pump(const Duration(seconds: 1));
      expect(page.inFetchReply, isFalse);
      expect(page.trees, 0);
      expect(page.nextOffset, 'second');
      expect(page.loadingState.peek().data!, hasLength(1));
      await tester.pump(const Duration(seconds: 3));
      expect(page.requests, hasLength(3));
      final end = page.nextReplyRound();
      page.finish(3, '', 4);
      await end;
      expect(page.inFetchReply, isFalse);
      expect(page.trees, 1);
      expect(page.progress.peek(), 1);
      expect(page.paginationError.peek(), isNull);
      expect(page.loadingState.peek().data!, hasLength(2));
    },
  );
  testWidgets(
    'refresh detaches old reads immediately and a manual scroll takes the scheduled page',
    (tester) async {
      final page = _Page()
        ..start()
        ..finish(0, 'first', 3);
      addTearDown(page.dispose);
      await tester.pump();
      final initial = page.nextReplyRound();
      final token = page.pageRead.token!;
      final refresh = page.onRefresh();
      expect(token.isCancelled, isTrue);
      expect(page.requests, hasLength(3));
      page.finish(2, 'new', 5);
      await refresh;
      page.finish(1, '', 4);
      await initial;
      expect(page.nextOffset, 'new');
      expect(page.trees, 0);
      expect(page.progress.peek(), .1);
      final load = page.nextReplyRound();
      page.finish(3, 'next', 6);
      await load;
      final user = page.onLoadMore();
      expect(page.requests, hasLength(5));
      page.finish(4, 'final', 7);
      await user;
      page.dispose();
      await tester.pump(const Duration(seconds: 1));
      expect(page.requests, hasLength(5));
      expect(page.trees, 0);
    },
  );
  testWidgets(
    'changes of account during delay and during network response cannot complete a tree',
    (tester) async {
      int? account = 1;
      var completed = 0;
      final pending = <Completer<ThreadStep>>[];
      final run = ThreadTraversal(
        session: () => account,
        next: () {
          final result = Completer<ThreadStep>();
          pending.add(result);
          return result.future;
        },
        complete: () => completed++,
      );
      final first = run.start();
      pending.single.complete(.more);
      await first;
      account = 2;
      await tester.pump(const Duration(seconds: 1));
      expect(run.running, isFalse);
      expect(pending, hasLength(1));
      final second = run.start();
      account = 3;
      pending.last.complete(.complete);
      await second;
      expect(completed, 0);
      expect(run.running, isFalse);
      account = null;
      await run.start();
      expect(pending, hasLength(2));
    },
  );
  test('dialog pages have their own rows and no detail root', () {
    final row = ReplyInfo(id: Int64(9));
    final page = DialogListReply(replies: [row])
      ..ensurePaginationReply().nextOffset = 'd';
    final data = ThreadPage.dialog(page);
    expect(data.rows.single, same(row));
    expect(data.root, isNull);
    expect(data.offset, 'd');
    expect(data.cards, isEmpty);
  });
}
