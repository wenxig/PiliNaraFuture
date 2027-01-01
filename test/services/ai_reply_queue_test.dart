import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/services/ai_reply/prediction_queue.dart';
import 'package:pilinarafuture/services/ai_reply/worker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('visible rows overtake prefetch, abandoned work never starts', () async {
    final queue = PredictionQueue();
    final gate = Completer<Decisions>();
    final order = <int>[];
    final running = queue.predict('text', () => true, () => gate.future);
    final priorities = <bool?>[true, false, false];
    final pending = [
      for (var i = 0; i < priorities.length; i++)
        queue.predict('text', () => priorities[i], () async {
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
    final a = queue.predict('image', () => first, run, avatar: key);
    final b = queue.predict('image', () => true, run, avatar: key);
    first = null;
    gate.complete({
      'image': {'present': 0.9},
    });
    (await a)['confidence'] = 1;
    expect((await b)['present'], 0.9);
    final hit = await queue.predict('image', () => true, run, avatar: key);
    expect(hit.containsKey('confidence'), isFalse);
    expect(calls, 1);
    await appPerformance.stop();
    final stats = appPerformance.report!.caches[CacheKind.replyAvatar]!;
    expect((stats.hits, stats.shared, stats.misses), (1, 1, 1));
    await queue.predict('image', () => true, run, avatar: ('other', 'face'));
    await queue.predict('image', () => true, run, avatar: ('video', 'new'));
    expect(calls, 3);
    queue.clearAvatars();
    await queue.predict('image', () => true, run, avatar: key);
    expect(calls, 4);
  });

  test(
    'timeout and native errors share one retry, failure is not cached',
    () async {
      final queue = PredictionQueue();
      var attempts = 0;
      const key = ('video', 'avatar');
      final result = await queue.predict('image', () => true, () async {
        if (++attempts == 1) throw TimeoutException('timeout');
        return {
          'image': {'error': 'native error'},
        };
      }, avatar: key);
      expect(result['error'], 'native error');
      expect(attempts, 2);
      final recovered = await queue.predict('image', () => true, () async {
        if (++attempts == 3) throw StateError('worker exited');
        return {
          'image': {'present': 0.2},
        };
      }, avatar: key);
      expect(attempts, 4);
      expect(recovered['present'], 0.2);
    },
  );
}
