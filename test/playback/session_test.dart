import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/playback/session.dart';
import 'package:pilinarafuture/playback/status.dart';

void main() {
  late PlaybackSession session;
  setUp(() => session = PlaybackSession());
  tearDown(() => session.close());
  test('a superseded error never reaches the successor, and only the latest source opens', () async {
    final gate = Completer<void>();
    final waiting = Completer<void>();
    final opened = <int>[];
    final first = session.open(
      autoplay: true,
      prepare: (load) async {
        opened.add(0);
        await gate.future;
        expect(load.current, isFalse);
        throw StateError('stale');
      },
    );
    final skipped = session.open(
      autoplay: true,
      prepare: (_) async => opened.add(1),
    );
    final last = session.open(
      autoplay: false,
      prepare: (load) async {
        opened.add(2);
        await waiting.future;
      },
    );
    expect(await skipped, isNull);
    expect(opened, [0]);
    gate.complete();
    expect(await first, isNull);
    expect(session.processing, isTrue);
    expect(opened, [0, 2]);
    waiting.complete();
    expect((await last)?.current, isTrue);
    expect(session.status.peek(), DataStatus.loaded);
  });

  test('a user command while opening replaces autoplay and invalidates earlier transport intents only', () async {
    final result = session.open(autoplay: true, prepare: (_) async {});
    final play = session.command(playing: true);
    final rate = session.rate.begin();
    final pause = session.command(playing: false);
    expect(play(), isFalse);
    expect((await result)?.autoplay, isFalse);
    expect(rate(), isTrue);
    expect(pause(), isTrue);
    session.handoff();
    expect(rate(), isFalse);
    expect(pause(), isFalse);
    expect(session.status.peek(), DataStatus.loaded);
  });

  test('a failed source can be replaced, and disposing while opening never revives a queued load', () async {
    await expectLater(
      session.open(
        autoplay: true,
        prepare: (_) async => throw StateError('failed'),
      ),
      throwsStateError,
    );
    expect(session.status.peek(), DataStatus.error);
    final gate = Completer<void>();
    final opening = session.open(autoplay: false, prepare: (_) => gate.future);
    final pending = session.open(
      autoplay: true,
      prepare: (_) async => fail('pending'),
    );
    session.close();
    expect(await pending, isNull);
    gate.complete();
    expect(await opening, isNull);
    expect(
      await session.open(autoplay: true, prepare: (_) async => fail('closed')),
      isNull,
    );
    expect(session.status.peek(), DataStatus.none);
  });

  test('synchronous listeners can replace a selection while readiness is published', () async {
    final ready = Completer<SourceLoad?>();
    final stop = session.status.subscribe((value) {
      if (value == DataStatus.loaded && !ready.isCompleted) {
        ready.complete(session.open(autoplay: false, prepare: (_) async {}));
      }
    });
    expect(await session.open(autoplay: true, prepare: (_) async {}), isNull);
    expect((await ready.future)?.current, isTrue);
    stop();
  });
  test('an automatic retry waits for the decoder, honours pause and can be requested manually', () async {
    final opened = Completer<void>();
    final initial = session.open(autoplay: true, prepare: (_) => opened.future);
    var attempts = 0;
    Future<bool> retry(SourceLoad load) async {
      attempts++;
      return load.autoplay;
    }

    final pending = session.reopen(retry);
    expect(await session.reopen(retry), isFalse);
    expect(attempts, 0);
    session.command(playing: false);
    opened.complete();
    await initial;
    expect(await pending, isFalse);
    expect(attempts, 0);
    expect(await session.reopen(retry), isFalse);
    expect(await session.reopen(retry, manual: true), isTrue);
    expect(attempts, 1);
  });

  test('replacing a source drains an existing retry and cannot start another retry from the old URL', () async {
    await session.open(autoplay: true, prepare: (_) async {});
    final gate = Completer<void>();
    final order = <String>[];
    final retry = session.reopen((load) async {
      order.add('retry');
      await gate.future;
      expect(load.current, isFalse);
      return true;
    });
    final next = session.open(
      autoplay: true,
      prepare: (_) async => order.add('next'),
    );
    expect(await session.reopen((_) async => fail('wrong source')), isFalse);
    expect(order, ['retry']);
    gate.complete();
    expect(await retry, isFalse);
    expect((await next)?.current, isTrue);
    expect(order, ['retry', 'next']);
  });

  test('recovery of an already loaded decoder survives owner handoff without reviving an obsolete command', () async {
    final source = await session.open(autoplay: false, prepare: (_) async {});
    session.handoff();
    expect(source!.current, isFalse);
    expect(
      await session.reopen((_) async => fail('unexpected autoplay')),
      isFalse,
    );
    expect(
      await session.reopen((load) async => !load.autoplay, allowPaused: true),
      isTrue,
    );
  });

  test(
    'only the latest seek on the same decoder can publish a position',
    () async {
      Future<SourceLoad?> open() =>
          session.open(autoplay: true, prepare: (_) async {});
      await open();
      final stale = session.seek.begin();
      final current = session.seek.begin();
      session.command(playing: false);
      expect(stale(), isFalse);
      expect(current(), isTrue);
      expect(await session.reopen((_) async => true), isFalse);
      expect(current(), isTrue);
      expect(await session.reopen((_) async => true, manual: true), isTrue);
      expect(current(), isFalse);
      final old = session.seek.begin();
      await open();
      expect(old(), isFalse);
      final firstOwner = session.seek.begin();
      session.handoff();
      expect(firstOwner(), isFalse);
      final secondOwner = session.seek.begin();
      session.close();
      expect(secondOwner(), isFalse);
    },
  );

  test('recording separates queue delay, source preparation, cancellation and recovery failure', () async {
    var us = 0;
    final recording = Recording(nowUs: () => us);
    session = PlaybackSession(
      observe: (op) => recording.begin(op, Scene.video),
    );
    final gate = Completer<void>();
    final first = session.open(autoplay: true, prepare: (_) => gate.future);
    us = 10;
    final skipped = session.open(
      autoplay: true,
      prepare: (_) async => fail('cancelled'),
    );
    us = 20;
    final last = session.open(
      autoplay: true,
      prepare: (_) async {
        us = 80;
      },
    );
    us = 55;
    gate.complete();
    await Future.wait([first, skipped, last]);
    await expectLater(
      session.reopen((_) async => throw StateError('sensitive text')),
      throwsStateError,
    );
    final spans = recording.report().spans;
    final sources = spans.where(
      (span) => span.operation == Operation.mediaSource,
    );
    expect(sources.map((e) => e.outcome), [
      Outcome.cancelled,
      Outcome.cancelled,
      Outcome.success,
    ]);
    expect(sources.last.durationUs, 60);
    final waits = spans.where((s) => s.operation == Operation.mediaWait);
    expect(waits.map((s) => s.durationUs), [10, 35]);
    expect(waits.map((s) => s.outcome), [Outcome.cancelled, Outcome.success]);
    expect(spans.last.operation, Operation.mediaReopen);
    expect(spans.last.outcome, Outcome.failed);
  });
}
