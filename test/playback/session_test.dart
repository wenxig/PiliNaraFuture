import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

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
}
