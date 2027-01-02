import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/pagination.pb.dart';

DetailItem row(int id, {List<int> parts = const [], int? selected}) =>
    DetailItem(
      item: PlayItem(
        oid: Int64(id),
        itemType: 1,
        subId: [if (selected != null) Int64(selected)],
      ),
      parts: [
        for (final part in parts) BKArcPart(oid: Int64(id), subId: Int64(part)),
      ],
    );

Success<PlaylistResp> page(
  List<DetailItem> rows, {
  String? before,
  String? after,
}) => Success(
  PlaylistResp(
    list: rows,
    reachStart: before == null,
    reachEnd: after == null,
    paginationReply: PaginationReply(prev: before, next: after),
  ),
);

void main() {
  late AudioQueue queue;
  late DetailItem first, second, third;
  final reads = <(PlaylistQuery, Completer<LoadingState<PlaylistResp>>)>[];
  final published = <DetailItem>[];
  final failures = <Failure>[];
  setUp(() {
    reads.clear();
    failures.clear();
    published.clear();
    first = row(1, parts: [10, 11, 12]);
    second = row(2);
    third = row(3, selected: 30);
    queue = AudioQueue(
      initial: AudioTrack(oid: Int64.ONE, subId: [Int64(10)], itemType: 1),
      read: (query) {
        final done = Completer<LoadingState<PlaylistResp>>();
        reads.add((query, done));
        return done.future;
      },
      present: published.add,
      failed: failures.add,
    );
  });
  tearDown(() => queue.close());
  Future<void> start() async {
    final initial = queue.reload();
    reads.single.$2.complete(
      page([first, second, third], before: 'before', after: 'after'),
    );
    await initial;
  }

  test('previous and next fetch independently, join duplicate reads and preserve a pending choice on insertion', () async {
    await start();
    final pending = queue.choose(third)!;
    final next = queue.loadNext(), prev = queue.loadPrevious();
    expect(queue.loadNext(), same(next));
    expect(queue.loadPrevious(), same(prev));
    expect(reads.length, 3);
    expect(reads[1].$1.cursor, 'after');
    expect(reads[2].$1.cursor, 'before');
    reads[2].$2.complete(page([row(4), row(5)]));
    await prev;
    expect(queue.window.peek().current, 2);
    expect(queue.window.peek().pending, 4);
    reads[1].$2.complete(page([row(6)]));
    await next;
    expect(queue.window.peek().items.length, 6);
    expect(queue.commit(pending), isTrue);
    expect(queue.window.peek().current, 4);
    expect(published, [first, third]);
    expect(queue.window.peek().hasNext, isFalse);
  });

  test(
    'a change in order revokes both edges and earlier order responses',
    () async {
      await start();
      final prev = queue.loadPrevious();
      final next = queue.loadNext();
      final firstChange = queue.reload(ListOrder.ORDER_REVERSE);
      final secondChange = queue.reload(ListOrder.ORDER_RANDOM);
      expect(queue.reload(ListOrder.ORDER_RANDOM), same(secondChange));
      expect(reads.length, 5);
      reads.last.$2.complete(page([third, first, second]));
      await secondChange;
      reads[1].$2.complete(page([row(7)]));
      reads[2].$2.complete(const Failure('ignored'));
      reads[3].$2.complete(page([third, second, first]));
      await Future.wait([prev, next, firstChange]);
      final result = queue.window.peek();
      expect(result.order, ListOrder.ORDER_RANDOM);
      expect(result.current, 1);
      expect(result.items, [third, first, second]);
      expect(failures, isEmpty);
    },
  );

  test('rapid stepping finishes parts first and accepts only a matching successful load', () async {
    await start();
    final next = queue.step(forward: true)!;
    final following = queue.step(forward: true)!;
    expect(next.part, Int64(11));
    expect(following.part, Int64(12));
    expect(queue.current.part, Int64(10));
    expect(queue.commit(next), isFalse);
    queue.cancel(next);
    expect(queue.commit(following), isTrue);
    expect(queue.current.part, Int64(12));
    final blank = queue.step(forward: true)!;
    expect(blank.part, Int64(2));
    queue.cancel(blank);
    expect(queue.window.peek().pending, isNull);
    expect(queue.current.part, Int64(12));
    expect(queue.step(forward: false), isNull);
  });

  test('loading failures preserve existing content and selected order and allow explicit retry', () async {
    await start();
    final reload = queue.reload(ListOrder.ORDER_REVERSE);
    reads.last.$2.complete(const Failure('offline'));
    await reload;
    expect(queue.window.peek().order, ListOrder.ORDER_NORMAL);
    expect(queue.window.peek().items.length, 3);
    expect(failures.single.errMsg, 'offline');
    final edge = queue.loadNext();
    reads.last.$2.complete(const Failure('offline'));
    await edge;
    expect(queue.window.peek().hasNext, isTrue);
    final retry = queue.loadNext();
    reads.last.$2.complete(page([row(4)], after: 'after'));
    await retry;
    await queue.loadNext();
    expect(queue.window.peek().items.length, 4);
    expect(queue.window.peek().hasNext, isFalse);
    expect(reads.length, 4);
  });

  test(
    'old buttons cannot remove replacement rows or a pending selection',
    () async {
      await start();
      final pending = queue.choose(second)!;
      queue
        ..remove(first)
        ..remove(second);
      expect(queue.window.peek().items.length, 3);
      final change = queue.reload(ListOrder.ORDER_REVERSE);
      final replacement = row(2);
      reads.last.$2.complete(page([row(3), replacement, row(1)]));
      await change;
      queue.remove(third);
      expect(queue.choose(third), isNull);
      expect(queue.commit(pending), isTrue);
      expect(published.last, same(replacement));
      queue.remove(queue.window.peek().items.first);
      expect(queue.window.peek().current, 0);
      expect(queue.window.peek().items.first, same(replacement));
    },
  );

  test('repeated video IDs match the current part, a missing anchor does not replace the visible window', () async {
    final initial = queue.reload();
    reads.single.$2.complete(page([row(1, selected: 8), row(1, selected: 10)]));
    await initial;
    expect(queue.window.peek().current, 1);
    final change = queue.reload(ListOrder.ORDER_REVERSE);
    reads.last.$2.complete(page([row(2)]));
    await change;
    expect(queue.window.peek().items.length, 2);
    expect(queue.window.peek().current, 1);
    expect(queue.window.peek().order, ListOrder.ORDER_NORMAL);
  });

  test('closing prevents late publication and command execution', () async {
    await start();
    final load = queue.loadNext();
    final selected = queue.choose(third)!;
    queue.close();
    reads.last.$2.complete(page([row(99)]));
    await load;
    expect(queue.commit(selected), isFalse);
    expect(queue.window.peek().items.length, 3);
    expect(queue.step(forward: true), isNull);
    expect(published, [first]);
    await queue.reload();
    expect(reads.length, 2);
  });
}
