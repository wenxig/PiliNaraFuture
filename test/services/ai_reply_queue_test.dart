import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/prediction_queue.dart';
import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/observability/performance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('visible rows overtake prefetch, abandoned work never starts', () async {
    final queue = PredictionQueue();
    final gate = Completer<Decisions>();
    final order = <int>[];
    final running = queue.predict(.text, () => true, () => gate.future);
    final priorities = <bool?>[true, false, false];
    final pending = [
      for (var i = 0; i < priorities.length; i++)
        queue.predict(.text, () => priorities[i], () async {
          order.add(i);
          return {
            'text': {'score': i},
          };
        }),
    ];
    priorities.setAll(0, [false, null, true]);
    queue.discardUnused();
    expect((await pending[1])['skipped'], isNotNull);
    gate.complete({
      'text': {'score': 0},
    });
    await Future.wait([running, ...pending]);
    expect(order, [2, 0]);
  });

  test('shares queued and completed avatars only within one video', () async {
    final queue = PredictionQueue();
    final gate = Completer<Decisions>();
    var calls = 0;
    bool? first = true;
    Future<Decisions> run() {
      calls++;
      return gate.future;
    }

    const key = ('video', 'face');
    appPerformance.start();
    addTearDown(appPerformance.clear);
    final a = queue.predict(.image, () => first, run, avatar: key);
    final b = queue.predict(.image, () => true, run, avatar: key);
    first = null;
    gate.complete({
      'image': {'present': 0.9},
    });
    (await a)['confidence'] = 1;
    expect((await b)['present'], 0.9);
    final hit = await queue.predict(.image, () => true, run, avatar: key);
    expect(hit.containsKey('confidence'), isFalse);
    expect(calls, 1);
    await appPerformance.stop();
    final stats = appPerformance.report!.caches[CacheKind.replyAvatar]!;
    expect((stats.hits, stats.shared, stats.misses), (1, 1, 1));
    await queue.predict(.image, () => true, run, avatar: ('other', 'face'));
    await queue.predict(.image, () => true, run, avatar: ('video', 'new'));
    expect(calls, 3);
    queue.clearAvatars();
    await queue.predict(.image, () => true, run, avatar: key);
    expect(calls, 4);
  });

  test(
    'timeout and native errors share one retry, failure is not cached',
    () async {
      final queue = PredictionQueue();
      var attempts = 0;
      const key = ('video', 'avatar');
      final result = await queue.predict(.image, () => true, () async {
        if (++attempts == 1) throw TimeoutException('timeout');
        return {
          'image': {'error': 'native error'},
        };
      }, avatar: key);
      expect(result['error'], 'native error');
      expect(attempts, 2);
      final recovered = await queue.predict(.image, () => true, () async {
        if (++attempts == 3) throw StateError('worker exited');
        return {
          'image': {'present': 0.2},
        };
      }, avatar: key);
      expect(attempts, 4);
      expect(recovered['present'], 0.2);
    },
  );
  test(
    'combined stages retain partial success and retry only a failed stage',
    () async {
      final queue = PredictionQueue();
      final pending = <List<ReviewStage>>[];
      appPerformance.start();
      addTearDown(appPerformance.clear);
      final result = await queue.sender(() => true, (stages) async {
        pending.add(stages);
        if (stages.length == 2) {
          return {
            'username': {'label': 'avatar_match'},
            'text': {'error': 'secret-error'},
          };
        }
        return {
          'text': {'score': 0.75},
        };
      });
      expect(pending, [
        [ReviewStage.username, ReviewStage.text],
        [ReviewStage.text],
      ]);
      expect(result['username']?['label'], 'avatar_match');
      expect(result['text']?['score'], 0.75);
      await appPerformance.stop();
      final report = appPerformance.report!;
      expect(report.spans.map((s) => (s.operation, s.outcome)), [
        (Operation.commentQueue, Outcome.success),
        (Operation.commentSender, Outcome.failed),
        (Operation.commentText, Outcome.success),
      ]);
      expect(jsonEncode(report), isNot(contains('secret-error')));
    },
  );

  test('queued work keeps its own parent and handles cancellation', () async {
    final queue = PredictionQueue();
    final gate = Completer<Decisions>();
    appPerformance.start();
    addTearDown(appPerformance.clear);
    Future<Decisions> second() async => {
      'text': {'score': 2},
    };
    final first = appPerformance.measure(
      .commentFilter,
      () => queue.predict(.text, () => true, () => gate.future),
    );
    final next = appPerformance.measure(
      .commentFilter,
      () => queue.predict(.text, () => true, second),
    );
    bool? priority = false;
    final cancelled = queue.predict(.text, () => priority, second);
    priority = null;
    queue.discardUnused();
    expect((await cancelled)['skipped'], isNotNull);
    gate.complete({
      'text': {'score': 1},
    });
    expect((await first)['score'], 1);
    expect((await next)['score'], 2);
    await appPerformance.stop();
    final spans = appPerformance.report!.spans;
    final parents = spans
        .where((s) => s.operation == Operation.commentFilter)
        .map((s) => s.id)
        .toList();
    expect(parents, hasLength(2));
    expect(
      spans
          .where((s) => s.operation == Operation.commentText)
          .map((s) => s.parent),
      parents,
    );
    expect(
      spans.where((s) => s.operation == Operation.commentQueue).last.outcome,
      Outcome.cancelled,
    );
  });

  test(
    'a malformed avatar never enters the cache or survives replacement',
    () async {
      final queue = PredictionQueue();
      const key = ('oid', 'url');
      var count = 0;
      Future<Decisions> malformed() async {
        count++;
        return {
          'image': {'present': double.nan},
        };
      }

      final result = await queue.predict(
        .image,
        () => true,
        malformed,
        avatar: key,
      );
      expect(result['error'], isNotNull);
      expect(count, 2);
      final pending = Completer<Decisions>();
      final first = queue.predict(
        .image,
        () => true,
        () => pending.future,
        avatar: key,
      );
      queue.clearAvatars();
      Future<Decisions> valid() async => {
        'image': {'present': 0.8},
      };
      final second = queue.predict(.image, () => true, valid, avatar: key);
      pending.complete({
        'image': {'present': 0.2},
      });
      expect((await first)['present'], 0.2);
      expect((await second)['present'], 0.8);
      expect(
        (await queue.predict(
          .image,
          () => true,
          malformed,
          avatar: key,
        ))['present'],
        0.8,
      );
      expect(count, 2);
    },
  );

  test(
    'closing discards queued and future requests without retrying active work',
    () async {
      final queue = PredictionQueue();
      final gate = Completer<Decisions>();
      var calls = 0;
      Future<Decisions> run() {
        calls++;
        return gate.future;
      }

      final active = queue.predict(.username, () => true, run);
      final queued = queue.sender(() => true, (_) => run());
      queue.close();
      expect((await queued)['text']?['skipped'], isNotNull);
      expect(
        (await queue.predict(.text, () => true, run))['skipped'],
        isNotNull,
      );
      gate.completeError(StateError('worker exited'));
      expect((await active)['skipped'], isNotNull);
      expect(calls, 1);
    },
  );
}
