import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/sleep_timer.dart';

void main() {
  const minute = Duration(minutes: 1);
  const half = Duration(seconds: 30);
  late List<Object> events;
  late PlaybackTimer clock;
  late bool playing;
  late MediaOwner video;
  Completer<void>? saving;
  PlaybackTransport commands(String role) => PlaybackTransport(
    isPlaying: () => playing,
    play: () async => playing = true,
    pause: () async {
      events.add(role);
      playing = false;
    },
    interrupt: () => null,
    seek: (_) => null,
  );
  MediaOwner book(String role) => MediaOwner.audio(
    'book',
    transport: commands(role),
    controls: (hasEpisodes: () => false, next: () {}, previous: () {}),
  );
  void run(void Function(FakeAsync) check) => fakeAsync((time) {
    playing = true;
    saving = null;
    events = [];
    video = MediaOwner.video('video');
    clock = PlaybackTimer(elapsed: () => time.elapsed)
      ..connect(
        video: commands('video'),
        flush: () {
          events.add('flush');
          return saving?.future;
        },
        exit: () async => events.add('exit'),
        paused: () => events.add('paused'),
        failed: events.add,
      )
      ..attach(video);
    check(time);
    clock.close();
    expect(time.nonPeriodicTimerCount, 0);
  });

  test(
    'restarting replaces the only deadline and keeps the selected preferences',
    () => run((time) {
      clock.start(1);
      time.elapse(half);
      expect(clock.remaining, half);
      clock.start(2);
      time.elapse(half);
      expect(clock.state.peek().minutes, 2);
      expect(clock.remaining, const Duration(seconds: 90));
      expect(events, isEmpty);
      time.elapse(const Duration(seconds: 90));
      expect(events, ['video', 'paused']);
      expect(clock.active, isFalse);
      expect(clock.remaining, Duration.zero);
      clock.waitForEnd.value = true;
      clock
        ..start(1)
        ..start(0);
      time.elapse(minute);
      expect(clock.waitForEnd.peek(), isTrue);
      expect(events, ['video', 'paused']);
    }),
  );

  test(
    'only the exact completing owner consumes wait-for-end once',
    () => run((time) {
      final stale = MediaOwner.video('video');
      clock.waitForEnd.value = true;
      clock.start(1);
      time.elapse(minute);
      clock
        ..attach(video)
        ..detach(stale);
      expect(clock.state.peek().phase, SleepPhase.waiting);
      expect(clock.complete(stale), isFalse);
      expect(clock.complete(null), isFalse);
      expect(clock.complete(video), isTrue);
      expect(clock.complete(video), isFalse);
      expect(events, ['paused']);
      expect(clock.active, isFalse);
    }),
  );

  test(
    'leaving a waiting video never suppresses a different video or a live broadcast',
    () => run((time) {
      clock.waitForEnd.value = true;
      clock.start(1);
      time.elapse(minute);
      final room = MediaOwner.live(
        'live',
        controls: (toggleDanmaku: () {}, refresh: () async {}),
      );
      clock.attach(room);
      expect(clock.complete(room), isFalse);
      clock.start(1);
      time.elapse(minute);
      expect(events, ['video', 'paused']);
      expect(clock.waitForEnd.peek(), isTrue);
    }),
  );

  test(
    'an audio deadline during handoff is applied exactly once to the successor',
    () => run((time) {
      final a = book('old'), b = book('new');
      clock
        ..attach(a)
        ..start(1, audio: true);
      final key = clock.beginTransfer(a);
      expect(key, isNotNull);
      expect(clock.beginTransfer(a), isNull);
      clock.detach(a);
      time.elapse(minute);
      expect(clock.state.peek().phase, SleepPhase.deferred);
      expect(events, isEmpty);
      clock
        ..attach(b, transfer: key)
        ..resumeTransfer(key, a);
      expect(events, isEmpty);
      clock
        ..resumeTransfer(key, b)
        ..resumeTransfer(key, b);
      time.flushMicrotasks();
      expect(events, ['new', 'paused']);
    }),
  );

  test(
    'old route disposal and abandoned tokens cannot clear a rearmed timer',
    () => run((time) {
      final a = book('old'), b = book('new');
      clock
        ..attach(a)
        ..start(1, audio: true);
      final key = clock.beginTransfer(a);
      clock
        ..attach(b, transfer: key)
        ..resumeTransfer(key, b)
        ..detach(a);
      expect(clock.active, isTrue);
      clock
        ..start(2, audio: true)
        ..abandon(key)
        ..resumeTransfer(key, b);
      time.elapse(minute);
      expect(clock.remaining, minute);
      time.elapse(minute);
      expect(events, ['new', 'paused']);
    }),
  );

  test(
    'failed handoff resumes the previous intention, abandoning a detached handoff cancels it',
    () => run((time) {
      final a = book('old');
      clock
        ..attach(a)
        ..start(1, audio: true);
      final key = clock.beginTransfer(a);
      time.elapse(minute);
      clock.resumeTransfer(key, a, replaced: false);
      time.flushMicrotasks();
      expect(events, ['old', 'paused']);
      clock.start(1, audio: true);
      final orphan = clock.beginTransfer(a);
      clock
        ..detach(a)
        ..abandon(orphan);
      expect(clock.active, isFalse);
      time.elapse(minute);
      expect(events, ['old', 'paused']);
    }),
  );

  test(
    'manual article change while waiting stops the next item only on successful replacement',
    () => run((time) {
      final a = book('old'), b = book('new');
      clock.waitForEnd.value = true;
      clock
        ..attach(a)
        ..start(1, audio: true);
      time.elapse(minute);
      final first = clock.beginTransfer(a);
      expect(clock.complete(a), isFalse);
      clock.resumeTransfer(first, a, replaced: false);
      expect(clock.state.peek().phase, SleepPhase.waiting);
      final next = clock.beginTransfer(a);
      clock
        ..attach(b, transfer: next)
        ..resumeTransfer(next, b)
        ..detach(a);
      time.flushMicrotasks();
      expect(events, ['new', 'paused']);
    }),
  );

  test(
    'abandoned or replaced audio never falls through to the video decoder',
    () => run((time) {
      final a = book('old');
      clock
        ..attach(a)
        ..start(1, audio: true)
        ..beginTransfer(a)
        ..attach(video)
        ..detach(a);
      time.elapse(minute);
      expect(clock.active, isFalse);
      expect(events, isEmpty);
      clock
        ..attach(a)
        ..start(1, audio: true)
        ..detach(a);
      time.elapse(minute);
      expect(events, isEmpty);
    }),
  );

  test(
    'a paused player expires silently and audio exit does not flush a video',
    () => run((time) {
      playing = false;
      clock.waitForEnd.value = true;
      clock.start(1);
      time.elapse(minute);
      expect(clock.active, isFalse);
      expect(events, isEmpty);
      clock.action.value = SleepAction.exit;
      clock
        ..attach(book('audio'))
        ..start(1, audio: true);
      time.elapse(minute);
      expect(events, ['exit']);
    }),
  );

  test(
    'failed progress upload still allows exit and is reported by type',
    () => run((time) {
      saving = Completer<void>();
      clock.action.value = SleepAction.exit;
      clock.start(1);
      time.elapse(minute);
      expect(events, ['flush']);
      saving!.completeError(StateError('private detail'));
      time.flushMicrotasks();
      expect(events, ['flush', StateError, 'exit']);
    }),
  );

  test(
    'rescheduling, a new owner or closing revokes a pending exit',
    () => run((time) {
      clock.action.value = SleepAction.exit;
      for (final supersede in <void Function()>[
        () => clock.start(2),
        () => clock.attach(book('new')),
        clock.close,
      ]) {
        clock
          ..attach(video)
          ..start(1);
        saving = Completer<void>();
        time.elapse(minute);
        supersede();
        saving!.complete();
        time.flushMicrotasks();
      }
      expect(events, ['flush', 'flush', 'flush']);
    }),
  );
}
