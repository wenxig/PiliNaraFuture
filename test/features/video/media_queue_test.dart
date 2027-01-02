import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/application/media_queue.dart';
import 'package:pilinarafuture/features/video/domain/episode_path.dart';
import 'package:pilinarafuture/models/common/list_order.dart';
import 'package:pilinarafuture/models_new/media_list/media_list.dart';
import 'package:pilinarafuture/models_new/media_list/page.dart';

MediaListItemModel item(int id) => MediaListItemModel(
  aid: id,
  type: 2,
  bvid: 'v$id',
  pages: [Page(id: id * 101)],
);
MediaRows rows(int first, int count) =>
    List.generate(count, (offset) => item(first + offset));

void main() {
  test(
    'a shuffled page never drops a row, even when the current video is last',
    () async {
      for (var seed = 0; seed < 32; seed++) {
        final fetched = <int>[];
        final account = Object();
        var current = 'initial';
        final queue = MediaQueue(
          count: 61,
          random: Random(seed),
          initial: ListOrder.desc,
          account: () => account,
          current: () => current,
          read: (query) async {
            final n = query.number!;
            expect(query.anchor, isNull);
            expect(query.earlier, isFalse);
            expect(query.withCurrent, isFalse);
            fetched.add(n);
            return Success(rows((n - 1) * 20 + 1, n == 4 ? 1 : 20));
          },
          failed: (_) => fail('read failed'),
        );
        await queue.rotate(
          active: () => true,
          play: (first) => current = first.bvid!,
        );
        expect(queue.window.peek().order, ListOrder.shuffle);
        expect(fetched.single, isNot(4));
        for (int round = 0; round < 3; round++) {
          final old = queue.window.peek().items;
          final at = seed.isEven ? old.length - 1 : seed % old.length;
          current = old[at].bvid!;
          await queue.next();
          final after = queue.window.peek().items;
          expect(after.take(at + 1), old.take(at + 1));
          expect(after.where(old.contains), old);
        }
        await queue.next();
        expect(fetched, unorderedEquals([1, 2, 3, 4]));
        expect(
          queue.window.peek().items.map((e) => e.aid),
          unorderedEquals(List.generate(61, (i) => i + 1)),
        );
        expect(queue.window.peek().hasNext, isFalse);
        queue.close();
      }
    },
  );

  final calls = <(MediaPage, Completer<LoadingState<MediaRows>>)>[];
  final failures = <Failure>[];
  final plays = <int>[];
  late MediaQueue queue;
  late Object owner;
  setUp(() {
    calls.clear();
    failures.clear();
    plays.clear();
    owner = Object();
    queue = MediaQueue(
      initial: ListOrder.asc,
      current: () => 'v3',
      account: () => owner,
      count: 50,
      continueAt: 3,
      withCurrent: true,
      random: Random(1),
      failed: failures.add,
      read: (query) {
        final done = Completer<LoadingState<MediaRows>>();
        calls.add((query, done));
        return done.future;
      },
    );
  });
  tearDown(() => queue.close());
  void page(int start, int count) =>
      calls.last.$2.complete(Success(rows(start, count)));
  Future<void> start() async {
    final initial = queue.next();
    expect(queue.next(), same(initial));
    expect(calls.single.$1, (
      anchor: 3,
      type: null,
      number: null,
      earlier: false,
      descending: false,
      withCurrent: true,
    ));
    page(2, 3);
    await initial;
  }

  bool active() => true;

  EpisodeMove select() {
    final view = queue.window.peek();
    final index = view.items.indexWhere((e) => e.bvid == 'v4');
    if (index >= 0) {
      for (final item in view.items.skip(index + 1)) {
        if (item.playable) return PlayEpisode(item);
      }
    }
    return view.hasNext ? EpisodeEdge.readPage : EpisodeEdge.stop;
  }

  test('selection joins prefetch and crosses a page containing only non-video rows', () async {
    await start();
    final reading = queue.next();
    final pending = queue.atEdge(forward: true, active: active, select: select);
    expect(calls, hasLength(2));
    calls[1].$2.complete(Success([item(5)..type = 24]));
    await reading;
    expect(calls, hasLength(3));
    expect(calls[2].$1.anchor, 5);
    calls[2].$2.complete(Success([item(5)..type = 24, ...rows(6, 2)]));
    final move = await pending;
    expect((move as PlayEpisode).item.aid, 6);
    expect(calls, hasLength(3));
  });
  test(
    'failed pagination never wraps, retries, or plays on an abandoned intent',
    () async {
      await start();
      final pending = queue.atEdge(
        forward: true,
        active: active,
        select: select,
      );
      calls.last.$2.complete(const Failure('offline'));
      expect(await pending, EpisodeEdge.stop);
      expect(calls, hasLength(2));
      expect(failures, hasLength(1));
      var current = true;
      final retry = queue.atEdge(
        forward: true,
        active: () => current,
        select: select,
      );
      current = false;
      page(4, 4);
      expect(await retry, EpisodeEdge.stop);
      expect(select(), isA<PlayEpisode>());
    },
  );
  test('a cursor that returns only its old anchor is exhausted once', () async {
    await start();
    final pending = queue.atEdge(forward: true, active: active, select: select);
    page(4, 1);
    expect(await pending, EpisodeEdge.stop);
    expect(calls, hasLength(2));
    expect(queue.window.peek().hasNext, isFalse);
  });

  void play(MediaListItemModel first) => plays.add(first.aid!);
  Future<void> rotate() => queue.rotate(active: active, play: play);
  test('both cursors stay attached to their own edges and repeated boundary items do not duplicate', () async {
    await start();
    final before = queue.previous();
    final after = queue.next();
    expect(queue.previous(), same(before));
    expect(queue.next(), same(after));
    expect(calls[1].$1, (
      anchor: 2,
      type: 2,
      number: null,
      earlier: true,
      descending: false,
      withCurrent: false,
    ));
    expect(calls[2].$1.anchor, 4);
    page(4, 3);
    await after;
    calls[1].$2.complete(Success(rows(1, 2)));
    await before;
    expect(queue.window.peek().items.map((item) => item.aid), [
      1,
      2,
      3,
      4,
      5,
      6,
    ]);
    final repeated = queue.next();
    page(6, 1);
    await repeated;
    expect(queue.window.peek().hasNext, isFalse);
  });
  test('ordering supersedes a cursor and an older ordering without advancing a failed shuffle page', () async {
    await start();
    final cursor = queue.next();
    final older = rotate();
    final newer = rotate();
    expect(calls[2].$1.descending, isTrue);
    final initialNumber = calls[3].$1.number;
    expect(initialNumber, isNotNull);
    page(10, 4);
    await newer;
    calls[1].$2.complete(Success(rows(5, 2)));
    calls[2].$2.complete(Success(rows(20, 2)));
    await Future.wait([older, cursor]);
    expect(plays, hasLength(1));
    expect(
      queue.window.peek().items.map((row) => row.aid),
      unorderedEquals([10, 11, 12, 13]),
    );
    final failed = queue.next();
    final number = calls.last.$1.number;
    expect(number, isNot(initialNumber));
    calls.last.$2.complete(const Failure('offline'));
    await failed;
    final retry = queue.next();
    expect(calls.last.$1.number, number);
    page(21, 3);
    await retry;
    expect(queue.window.peek().items, hasLength(7));
    expect(failures, hasLength(1));
  });
  test('changing playback or account in a pending reorder never jumps back to that video', () async {
    await start();
    var enabled = true;
    final first = queue.rotate(active: () => enabled, play: play);
    enabled = false;
    page(5, 5);
    await first;
    expect(queue.window.peek().order, ListOrder.asc);
    final second = rotate();
    owner = Object();
    page(20, 3);
    await second;
    expect(plays, isEmpty);
    expect(queue.window.peek().order, ListOrder.asc);
    expect(queue.window.peek().items.first.aid, 2);
  });
  test('confirmation removes by media identity after insertion and filters a late response containing a deleted video', () async {
    await start();
    final items = queue.window.peek().items;
    final removed = Completer<bool>();
    final deleting = queue.remove(items.first, () => removed.future);
    expect(queue.remove(items.first, () => fail('duplicate')), same(deleting));
    await queue.remove(items[1], () => fail('current'));
    final before = queue.previous();
    page(1, 1);
    await before;
    final after = queue.next();
    removed.complete(true);
    await deleting;
    calls.last.$2.complete(Success([item(2), item(5)]));
    await after;
    expect(queue.window.peek().items.map((item) => item.aid), [1, 3, 4, 5]);
  });
  test('failed ordering and closed queues cannot overwrite or notify previous consumers', () async {
    await start();
    final old = queue.window.peek().items;
    final failed = rotate();
    calls.last.$2.complete(const Failure('offline'));
    await failed;
    expect(queue.window.peek().items, same(old));
    expect(queue.window.peek().order, ListOrder.asc);
    final pending = queue.next();
    queue.close();
    page(11, 2);
    await pending;
    expect(queue.window.peek().items, same(old));
    expect(failures, hasLength(1));
  });
}
