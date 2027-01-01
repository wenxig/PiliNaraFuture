import 'dart:async';

import '../discovery/fixtures.dart';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/pages/shorts/controller.dart';

void main() {
  tearDown(() => activeAccounts.restore([]));
  test('the starting clip and every accepted or rejected video are unique within a run', () async {
    final calls = <int>[];
    final items = [
      clip(1),
      clip(2),
      clip(3),
      clip(4),
      clip(5),
      clip(6, target: 'bangumi'),
    ];
    final feed = ShortsController(
      read: (i, _) async {
        calls.add(i);
        return Success(items);
      },
    )..start();
    addTearDown(feed.dispose);
    final initial = feed.activate(bvid: 'BV1', aid: 1, title: 'seed');
    expect(feed.loadMore(), same(initial));
    await initial;
    expect(feed.items.map((v) => v.aid), [1, 2, 3, 4, 5]);
    expect(feed.items.first.title, 'seed');
    feed.onPageChanged(2);
    final first = feed.items.first;
    expect(feed.reject(first), isTrue);
    expect(feed.reject(first), isFalse);
    expect(feed.activeIndex.value, 1);
    expect(feed.items[feed.activeIndex.value].aid, 3);
    await feed.loadMore();
    expect(feed.message.value, isNotNull);
    expect(calls, [0, 1, 2, 3]);
    expect(feed.items.map((v) => v.aid), [2, 3, 4, 5]);
    await feed.refresh();
    expect(feed.items.map((v) => v.aid), [1, 2, 3, 4, 5]);
    expect(feed.reject(first), isFalse);
    expect(feed.activeIndex.value, 0);
    expect(calls.last, 0);
  });
  test('no data and a failed page can be retried without skipping the failed index', () async {
    final calls = <int>[];
    final feed = ShortsController(
      read: (i, _) async {
        calls.add(i);
        return switch (calls.length) {
          4 => const Failure('offline'),
          5 => Success([clip(99)]),
          _ => const Success([]),
        };
      },
    )..start();
    addTearDown(feed.dispose);
    await feed.activate();
    expect(feed.message.value, isNotNull);
    await feed.loadMore();
    expect(feed.message.value, 'offline');
    await feed.loadMore();
    expect(calls, [0, 1, 2, 3, 3]);
    expect(feed.items.single.aid, 99);
    expect(feed.message.value, isNull);
    expect(feed.loading.value, isFalse);
  });
  test('hidden queues suspend reads and late replies after resume, account switch or disposal have no effect', () async {
    final tokens = <CancelToken>[];
    final pages = <Completer<LoadingState<List<RcmdVideoItemAppModel>>>>[];
    final feed = ShortsController(
      read: (i, token) {
        final c = Completer<LoadingState<List<RcmdVideoItemAppModel>>>();
        tokens.add(token);
        pages.add(c);
        return c.future;
      },
    )..start();
    addTearDown(feed.dispose);
    await feed.loadMore();
    expect(pages, isEmpty);
    final first = feed.activate();
    feed.pause();
    expect(tokens.first.isCancelled, isTrue);
    expect(feed.loading.value, isFalse);
    final second = feed.activate();
    activeAccounts.apply({.recommend: feedAccount(8)}, hasLogin: true);
    final third = feed.activate();
    expect(tokens[1].isCancelled, isTrue);
    expect(pages, hasLength(3));
    pages.last.complete(Success([clip(3)]));
    await third;
    pages[0].complete(Success([clip(1)]));
    pages[1].complete(const Failure('offline'));
    await Future.wait([first, second]);
    expect(feed.items.single.aid, 3);
    expect(feed.message.value, isNull);
    feed.pause();
    activeAccounts.restore([]);
    expect(feed.items, isEmpty);
    expect(pages, hasLength(3));
    final last = feed.activate();
    feed.dispose();
    expect(tokens.last.isCancelled, isTrue);
    pages.last.complete(Success([clip(5)]));
    await last;
    expect(feed.items, isEmpty);
  });
}
