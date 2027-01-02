import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/messages/data/notices.dart';
import 'package:pilinarafuture/features/messages/presentation/notices.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/item.dart';

import '../../fixtures/account.dart';

void main() {
  const page1 = (id: 5, time: 20);
  const page2 = (id: 1, time: 10);
  MsgLikeItem row(int? id) =>
      MsgLikeItem.fromJson({'id': id, 'notice_state': 0});
  late NoticeController<MsgLikeItem> model;
  late LoadingState<NoticeBatch<MsgLikeItem>> result;
  late Completer<LoadingState<void>> deleted;
  Completer<void>? barrier;
  final reads = <NoticeCursor?>[];
  final removed = <int>[];
  final acknowledged = <int>[];
  List<int?> rows() =>
      model.loadingState.peek().data!.map((item) => item.id).toList();
  setUp(() async {
    result = Success(
      NoticeBatch(
        latest: [row(4), row(4)],
        rows: [row(4), row(3), row(2)],
        next: page1,
        readThrough: 5,
      ),
    );
    barrier = null;
    deleted = Completer();
    reads.clear();
    removed.clear();
    acknowledged.clear();
    model = NoticeController(
      NoticeSource<MsgLikeItem>(
        id: (item) => item.id,
        read: (cursor) async {
          reads.add(cursor);
          final data = result;
          await barrier?.future;
          return data;
        },
        remove: (id) {
          removed.add(id);
          return deleted.future;
        },
        acknowledge: (id) async {
          acknowledged.add(id);
          return const Success(null);
        },
      ),
    )..start();
    await model.queryData();
  });
  tearDown(() => model.dispose());

  test(
    'a reordered deletion updates both sections once by server ID',
    () async {
      final work = model.remove(4);
      expect((await model.remove(4)).isSuccess, isFalse);
      expect((await model.remove(null)).isSuccess, isFalse);
      result = Success(
        NoticeBatch(latest: [row(3), row(4)], rows: [row(2), row(4), row(1)]),
      );
      await model.onRefresh();
      deleted.complete(const Success(null));
      await work;
      expect(removed, [4]);
      expect(rows(), [2, 1]);
      expect(model.latest.single.id, 3);
      await model.onRefresh();
      expect(rows(), [2, 1]);
    },
  );
  test('an in-flight page cannot resurrect an item or overwrite a just-saved preference', () async {
    result = Success(
      NoticeBatch(
        latest: [row(3), row(2)],
        rows: [row(1), row(2), row(1), row(null), row(null)],
        readThrough: 1,
        next: page2,
      ),
    );
    barrier = Completer();
    final work = model.onLoadMore();
    final pending = model.remove(2);
    deleted.complete(const Success(null));
    await pending;
    await model.edit(
      3,
      (_) async => const Success(null),
      change: (item) => item.noticeState = 1,
    );
    barrier!.complete();
    await work;
    expect(rows(), [4, 3, 1, null, null]);
    expect(model.latest.map((item) => item.id), [4, 3]);
    expect(model.latest.last.noticeState, 1);
    expect(acknowledged, [5]);
  });
  test('overlap, pagination failure and a cursor cycle all have deterministic exits', () async {
    result = const Failure('offline');
    await model.onLoadMore();
    expect(model.manual, isTrue);
    result = Success(NoticeBatch(rows: [row(2)], next: page2));
    await model.onLoadMore();
    expect(model.manual, isTrue);
    result = Success(NoticeBatch(rows: [row(1)], next: page1));
    await model.onLoadMore();
    expect(model.isEnd, isTrue);
    await model.onLoadMore();
    expect(reads, [null, page1, page1, page2]);
    expect(rows(), [4, 3, 2, 1]);
    result = Success(NoticeBatch(rows: [row(4)], next: page1));
    await model.onRefresh();
    expect(model.isEnd, isFalse);
    expect(rows(), [4]);
  });

  test('failed removal or owner disposal never edits another list', () async {
    final work = model.remove(3);
    deleted.complete(const Failure('offline'));
    expect(await work, const Failure('offline'));
    expect(rows(), [4, 3, 2]);
    deleted = Completer();
    final retry = model.remove(3);
    model.dispose();
    deleted.complete(const Success(null));
    expect((await retry).isSuccess, isFalse);
    expect(rows(), [4, 3, 2]);
    expect(removed, [3, 3]);
  });

  test('an account round trip invalidates all reads and deletes, other roles do not', () async {
    final old = activeAccounts.main;
    final video = activeAccounts.video;
    addTearDown(
      () => activeAccounts.apply({
        .main: old,
        .video: video,
      }, hasLogin: old.isLogin),
    );
    activeAccounts.apply({.video: fixtureAccount(23)}, hasLogin: old.isLogin);
    expect(model.current, isTrue);
    final work = model.remove(3);
    activeAccounts
      ..apply({.main: fixtureAccount()}, hasLogin: true)
      ..apply({.main: old}, hasLogin: old.isLogin);
    deleted.complete(const Success(null));
    expect((await work).isSuccess, isFalse);
    await model.onRefresh();
    expect(model.current, isFalse);
    expect(rows(), [4, 3, 2]);
    expect(reads, [null]);
  });
}
