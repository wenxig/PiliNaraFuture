import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/application/scheduler.dart';
import 'package:pilinarafuture/features/danmaku/application/segments.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

void main() {
  final empty = Success(DmSegMobileReply());
  testWidgets(
    'a cold seek at a boundary loads both visible segments before look-ahead',
    (tester) async {
      final calls = <int>[];
      final scheduler = DanmakuScheduler(
        read: (index) async {
          calls.add(index);
          return empty;
        },
        received: (index, _) async {},
        missing: (_) => fail('no failures'),
        onError: (e, t) => fail(e.toString()),
      )..focus(3, previous: true, prefetch: true);
      expect(calls, [3, 2]);
      expect(scheduler.loaded(2), isFalse);
      await tester.pump();
      expect(calls, [3, 2, 4]);
      expect(scheduler.loaded(2), isTrue);
      scheduler
        ..focus(3, previous: true)
        ..focus(0, previous: true);
      await tester.pump();
      expect(calls, [3, 2, 4, 0]);
      scheduler.close();
    },
  );
  testWidgets(
    'only two active requests; seeks replace obsolete waiting segments',
    (tester) async {
      final requests = <int, Completer<SegmentResult>>{};
      final attempts = <int>[];
      final segments = <int>[];
      final scheduler = DanmakuScheduler(
        read: (i) {
          attempts.add(i);
          final reply = Completer<SegmentResult>();
          requests[i] = reply;
          return reply.future;
        },
        received: (i, _) async => segments.add(i),
        missing: (_) => fail('no failures'),
        onError: (e, t) => fail(e.toString()),
      )..focus(0, prefetch: true);
      for (var i = 1; i < 200; i++) {
        scheduler.focus(i, prefetch: true);
      }
      expect(attempts, [0, 1]);
      requests[1]!.complete(empty);
      await tester.pump();
      expect(attempts, [0, 1, 199]);
      requests[0]!.complete(empty);
      await tester.pump();
      expect(attempts, [0, 1, 199, 200]);
      scheduler.close();
      requests[199]!.complete(empty);
      requests[200]!.complete(empty);
      await tester.pump();
      expect(segments, [1, 0]);
    },
  );
  testWidgets(
    'five failed look-aheads flush the tail, but entering the segment retries immediately',
    (tester) async {
      var now = Duration.zero;
      final calls = <int>[];
      final merged = <int>[];
      final missing = <int>[];
      final scheduler = DanmakuScheduler(
        read: (i) async {
          calls.add(i);
          if (i == 1 && calls.length <= 6) return const Failure(null);
          return empty;
        },
        now: () => now,
        received: (i, _) async => merged.add(i),
        missing: missing.add,
        onError: (e, t) => fail(e.toString()),
      );
      for (var i = 1; i <= 5; i++) {
        scheduler.focus(0, prefetch: true);
        await tester.pump();
        for (var tick = 0; tick < 100; tick++) {
          scheduler.focus(0, prefetch: true);
        }
        await tester.pump();
        expect(calls, hasLength(i + 1));
        now += const Duration(seconds: 5);
      }
      expect(merged, [0]);
      expect(missing, [1]);
      expect(scheduler.unavailable(1), isTrue);
      scheduler.focus(0, prefetch: true);
      await tester.pump();
      expect(calls, hasLength(6));
      scheduler.focus(1);
      await tester.pump();
      expect(merged, [0, 1]);
      expect(scheduler.unavailable(1), isFalse);
    },
  );
  testWidgets(
    'a failed foreground request backs off without a recurring timer or frame loop',
    (tester) async {
      var now = Duration.zero;
      var calls = 0;
      final errors = <Object>[];
      final scheduler = DanmakuScheduler(
        read: (_) {
          calls++;
          throw StateError('offline');
        },
        now: () => now,
        received: (_, _) async => fail('offline'),
        missing: (_) => fail('unexpected'),
        onError: (e, t) => errors.add(e),
      )..focus(1);
      await tester.pump();
      for (var i = 0; i < 30; i++) {
        scheduler.focus(1);
      }
      await tester.pump();
      expect(calls, 1);
      now += const Duration(seconds: 1);
      scheduler.focus(1);
      await tester.pump();
      expect(errors, hasLength(2));
      now += const Duration(hours: 1);
      scheduler
        ..close()
        ..focus(1);
      expect(calls, 2);
    },
  );
}
