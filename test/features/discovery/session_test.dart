import 'dart:async';
import 'dart:typed_data';

import 'fixtures.dart';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/discovery/data/preferences.dart';
import 'package:pilinarafuture/features/discovery/domain/order.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/pages/rcmd/controller.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
  });
  tearDownAll(Hive.close);
  setUp(() async {
    await localBoxes.localCache.clear();
    await localBoxes.setting.clear();
    await prefs.writeAll([
      K.rcmdSources.to(['app']),
      K.rcmdLoadLimit.to(1),
      K.savedRcmdTip.to(true),
      K.enableSaveLastData.to(true),
    ]);
  });
  tearDown(() => activeAccounts.restore([]));
  test(
    'reuses one rules snapshot until filters change, including direct restores',
    () async {
      final before = discoveryPreferences.rules;
      expect(discoveryPreferences.rules, same(before));
      await prefs.write(K.minDurationForRcmd.to(66));
      final changed = discoveryPreferences.rules;
      expect(changed, same(discoveryPreferences.rules));
      expect(changed, isNot(same(before)));
      expect(changed.input.minDuration, 66);
      await prefs.write(K.recommendBlockedMids.to({8: 'test'}));
      final now = discoveryPreferences.rules;
      expect(now.input.hidden.containsKey(8), isTrue);
      expect(changed.input.hidden.containsKey(8), isFalse);
      await localBoxes.localCache.clear();
      expect(discoveryPreferences.rules.input.hidden, isEmpty);
      const key = K.banWordForRecommend;
      expect(await discoveryPreferences.appendLiteral(key, '  a|b. '), isTrue);
      expect(await discoveryPreferences.appendLiteral(key, 'a|b.'), isFalse);
      expect(discoveryPreferences.rules.acceptsTitle('a|b.'), isFalse);
      expect(discoveryPreferences.rules.acceptsTitle('a'), isTrue);
      await prefs.reset(key);
      expect(discoveryPreferences.rules.acceptsTitle('a|b.'), isTrue);
    },
  );
  test(
    'refresh joins a pending read and consumes one cached slice per request',
    () async {
      final calls = <int>[];
      final feed = RcmdController(
        read: (_, index, _, _) async {
          calls.add(index);
          return Success([video(7), video(8), video(9)]);
        },
      )..start();
      addTearDown(feed.dispose);
      final first = feed.pageRead.pending;
      expect(feed.onRefresh(), same(first));
      await first;
      expect(feed.loadingState.value.data?.single.aid, 7);
      final more = feed.onLoadMore();
      expect(feed.onRefresh(), same(more));
      await more;
      expect(feed.loadingState.value.data?.map((e) => e.aid), [8, 7]);
      expect(feed.lastRefreshAt, 1);
      await feed.onLoadMore();
      expect(feed.loadingState.value.data?.map((e) => e.aid), [8, 7, 9]);
      expect(calls, [0]);
      await feed.onLoadMore();
      expect(feed.paused, isTrue);
      expect(calls, [0, 1]);
    },
  );
  test('empty successful first page pauses until manual continuation at the next index', () async {
    final calls = <int>[];
    final feed = RcmdController(
      read: (_, index, _, _) async {
        calls.add(index);
        return Success([if (index == 1) video(9)]);
      },
    )..start();
    addTearDown(feed.dispose);
    await feed.pageRead.pending;
    expect(feed.paused, isTrue);
    await Future.wait([feed.resume(), feed.resume()]);
    expect(calls, [0, 1]);
    expect(feed.paused, isFalse);
    expect(feed.loadingState.value.data?.single.aid, 9);
  });
  test('changes to filters during reads replace the batch and drop any unshown tail', () async {
    final calls = <(int, int)>[];
    final waiting = Completer<LoadingState<List<Recommendation>>>();
    final feed = RcmdController(
      read: (_, index, rules, _) async {
        calls.add((index, rules.input.minDuration));
        if (calls.length == 1) return waiting.future;
        return Success([video(calls.length), video(100)]);
      },
    )..start();
    addTearDown(feed.dispose);
    await prefs.write(K.minDurationForRcmd.to(55));
    waiting.complete(Success([video(10)]));
    await feed.pageRead.pending;
    expect(feed.loadingState.value.data?.single.aid, 2);
    await prefs.write(K.minDurationForRcmd.to(56));
    await feed.onLoadMore();
    expect(feed.loadingState.value.data?.single.aid, 3);
    expect(calls.skip(1), [(0, 55), (0, 56)]);
  });
  test('changing recommendation sources or role cancels freshly started reads, including A → B → A', () async {
    final calls =
        <
          (
            RcmdSource,
            int,
            CancelToken,
            Completer<LoadingState<List<Recommendation>>>,
          )
        >[];
    final feed = RcmdController(
      read: (source, index, _, token) {
        final c = Completer<LoadingState<List<Recommendation>>>();
        calls.add((source, index, token, c));
        return c.future;
      },
    )..start();
    addTearDown(feed.dispose);
    final first = feed.pageRead.pending!;
    activeAccounts.apply({.main: feedAccount(5)}, hasLogin: true);
    expect(calls.length, 1);
    activeAccounts.apply({.recommend: feedAccount(6)}, hasLogin: true);
    final second = feed.pageRead.pending!;
    activeAccounts.restore([]);
    final third = feed.pageRead.pending!;
    await prefs.write(K.rcmdSources.to(['web']));
    await Future<void>.delayed(Duration.zero);
    expect(calls.length, 4);
    expect(calls.last.$1, RcmdSource.web);
    expect(calls.every((e) => e.$2 == 0), isTrue);
    expect(calls.take(3).every((e) => e.$3.isCancelled), isTrue);
    calls.last.$4.complete(Success([video(9)]));
    await feed.pageRead.pending;
    for (final call in calls.take(3)) {
      call.$4.complete(Success([video(1)]));
    }
    await Future.wait([first, second, third]);
    expect(feed.loadingState.value.data?.single.aid, 9);
    final next = feed.onLoadMore();
    feed.dispose();
    expect(calls.last.$3.isCancelled, isTrue);
    calls.last.$4.complete(Success([video(11)]));
    await next;
    expect(feed.loadingState.value.data?.single.aid, 9);
  });
}
