import 'dart:math' as math;

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'transport.dart';

import 'package:pilinarafuture/services/thread_ripper/contracts.dart';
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

class FakeClock {
  int now = 0;
}

String urlFor(String host) => 'https://$host/upgcxcode/v/f.m4s?e=1&upsig=s';

MediaDescriptor descriptor({
  List<String> hosts = const [hA],
  int total = 1000,
  bool isAudio = false,
}) {
  final listed = hosts.isEmpty ? const [hA] : hosts;
  return MediaDescriptor(
    originalUrl: urlFor(listed.first),
    candidates: [
      for (final h in listed) MediaCandidate(url: urlFor(h), host: h),
    ],
    isAudio: isAudio,
    totalSize: total,
  );
}

/// One event boundary drains all pending stream and future microtasks.
Future<void> settle() => Future<void>.delayed(Duration.zero);

(ThreadRipperSession, FakeClock) sessionWith(
  MockMediaTransport transport, {
  double? bandwidth,
  int? indexEnd,
  void Function(void Function() tick)? onTick,
}) {
  final clock = FakeClock();
  final session = ThreadRipperSession(
    transport: transport,
    nowMs: () => clock.now,
    wallMs: () => 1000000000000, // signatures never expired
    requiredRateOf: bandwidth == null ? null : ((d) => bandwidth),
    indexEndOf: indexEnd == null ? null : ((d) => indexEnd),
    onTickRegistered: onTick,
    delay: (ms) async {},
    random: math.Random(1),
  );
  return (session, clock);
}

List<int> patternBytes(int from, int count) => [
  for (var i = 0; i < count; i++) (from + i) % 251,
];

const hA = 'upos-sz-mirror0a.bilivideo.com';
const hB = 'upos-sz-mirror0b.bilivideo.com';
const hC = 'upos-sz-mirror0c.bilivideo.com';
