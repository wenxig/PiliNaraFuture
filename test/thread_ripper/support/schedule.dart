import 'dart:math' as math;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'transport.dart';

import 'package:pilinarafuture/services/thread_ripper/scheduler.dart';

/// Drive packet delivery, the session ticker and the 16 ms coalescing timer
/// from the same clock, independently of other test engines and host load.
void scheduleTest(
  String name,
  void Function(
    FakeAsync time,
    ThreadRipperSession session,
    MockMediaTransport transport,
  )
  exercise,
) {
  test(name, () {
    fakeAsync((time) {
      final transport = MockMediaTransport();
      final session = ThreadRipperSession(
        transport: transport,
        nowMs: () => time.elapsed.inMilliseconds,
        wallMs: () => 1000000000000 + time.elapsed.inMilliseconds,
        random: math.Random(1),
      );
      try {
        exercise(time, session, transport);
      } finally {
        session.dispose();
      }
      time.flushMicrotasks();
      expect(time.periodicTimerCount, 0);
      expect(time.nonPeriodicTimerCount, 0);
    });
  });
}
