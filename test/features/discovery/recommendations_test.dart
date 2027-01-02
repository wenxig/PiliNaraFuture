import 'dart:async';

import 'fixtures.dart';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/discovery/application/recommendations.dart';
import 'package:pilinarafuture/features/discovery/domain/order.dart';
import 'package:pilinarafuture/features/discovery/domain/rules.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';

void main() {
  final rules = VideoRules(videoPolicy);
  test('interleaves by selected priority, rejects ads, live rows and both kinds of duplicates', () {
    final list = mixSources([
      [
        video(1),
        video(2),
        video(3)..goto = 'ad',
        video(4)..bvid = 'BV11',
        video(5)..goto = 'live',
        video(6),
      ],
      [
        video(11),
        video(2)..bvid = 'BV7',
        video(12),
        video(1)
          ..goto = 'bangumi'
          ..param = 42,
      ],
    ]);
    expect(list.map((v) => v.aid), [1, 11, 2, 12, 1, 6]);
  });
  test('per-source cursors only advance on success, in order even when a slower source fails', () async {
    final calls = <(RcmdSource, int)>[];
    final app = Completer<LoadingState<List<Recommendation>>>();
    final pages = RecommendationPages(
      sources: [.app, .web, .desktop],
      rules: rules,
      read: (source, index, policy, token) async {
        expect(policy, same(rules));
        calls.add((source, index));
        if (calls.length == 1) return app.future;
        if (calls.length == 2) throw StateError('unavailable');
        return Success([video(source.index + 11)]);
      },
    );
    final first = pages.fetch(CancelToken(), restart: true);
    expect(calls, [
      (RcmdSource.app, 0),
      (RcmdSource.web, 0),
      (RcmdSource.desktop, 0),
    ]);
    app.complete(Success([video(7), video(8)]));
    expect((await first).data.map((v) => v.aid), [
      7,
      RcmdSource.desktop.index + 11,
      8,
    ]);
    final next = await pages.fetch(CancelToken(), restart: false);
    expect(calls.skip(3), [
      (RcmdSource.app, 1),
      (RcmdSource.web, 0),
      (RcmdSource.desktop, 1),
    ]);
    expect(next.data.map((v) => v.aid), [
      for (final s in [RcmdSource.app, RcmdSource.web, RcmdSource.desktop])
        s.index + 11,
    ]);
    await pages.fetch(CancelToken(), restart: true);
    expect(calls.skip(6), calls.take(3));
  });
  test('cancellation and failed restarts do not skip pages or erase the last successful cursors', () async {
    final calls = <int>[];
    final pages = RecommendationPages(
      sources: [.app],
      rules: rules,
      read: (source, index, policy, token) async {
        calls.add(index);
        if (calls.length == 2) token.cancel();
        if (calls.length == 3) return const Failure('offline');
        return const Success([]);
      },
    );
    Future<LoadingState<List<Recommendation>>> read({bool restart = false}) =>
        pages.fetch(CancelToken(), restart: restart);
    await read();
    expect(((await read()) as Failure).kind, FailureKind.cancelled);
    expect((await read(restart: true) as Failure).errMsg, 'offline');
    await read();
    await pages.fetch(CancelToken()..cancel(), restart: true);
    expect(calls, [0, 1, 0, 1]);
  });
  test(
    'empty successful batches, partial reads and clock changes expire safely',
    () {
      var time = DateTime(2026);
      final buffer = RecommendationBuffer(now: () => time)
        ..store([video(5), video(6)]);
      expect(buffer.take(1, refresh: true).fresh, 1);
      time = time.add(const Duration(minutes: 29));
      expect(buffer.available, isTrue);
      time = time.add(const Duration(minutes: 1));
      expect(buffer.available, isFalse);
      buffer.store([video(7)]);
      time = time.subtract(const Duration(seconds: 1));
      expect(buffer.available, isFalse);
      buffer.store([]);
      expect(buffer.available, isFalse);
    },
  );
  test('pacing and de-duplication span page boundaries, with a marker only before retained cards', () {
    final buffer = RecommendationBuffer();
    final first = video(1, mid: 5);
    buffer.store([first, video(2, mid: 5)]);
    final old = buffer.take(0, refresh: true);
    buffer.store([video(3, mid: 5), video(4), video(1), video(6)]);
    expect(buffer.take(1, refresh: false).items.single.aid, 4);
    final retained = buffer.take(1, refresh: true, retain: old.items);
    expect(retained.items.map((v) => v.aid), [1, 2]);
    expect(retained.fresh, 1);
    expect(retained.marker, 1);
    expect(buffer.take(0, refresh: false).items.single.aid, 6);
    expect(buffer.available, isFalse);
    buffer.store([first]);
    expect(buffer.take(0, refresh: true, retain: [first]).marker, isNull);
    buffer.store([video(999)]);
    expect(
      buffer.take(0, refresh: true, retain: List.generate(201, video)).items,
      hasLength(51),
    );
  });
}
