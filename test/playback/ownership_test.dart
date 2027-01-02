import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/playback/ownership.dart';

void main() {
  late ActiveMedia media;
  late Object decoder;
  late Completer<void> pause;
  late List<String> events;
  late bool playing;
  final a = MediaOwner.video('video');
  final b = MediaOwner.video('video');

  PlaybackTransport commands(String name) => PlaybackTransport(
    decoder: () => decoder,
    isPlaying: () => playing,
    play: () async {
      events.add('play $name');
      playing = true;
    },
    pause: () async {
      events.add('pause $name');
      playing = false;
    },
    interrupt: () async {
      events.add('interrupt $name');
      await pause.future;
      playing = false;
    },
    seek: (_) async {},
  );

  setUp(() {
    events = [];
    playing = true;
    decoder = Object();
    pause = Completer<void>();
    media = ActiveMedia(commands('video'))..activate(a);
  });

  test('only an effective decoder transfer changes its revision', () {
    final slot = MediaSlot();
    expect(slot.release(a), isFalse);
    expect(slot.activate(a), isTrue);
    final first = slot.revision;
    expect(slot.activate(a), isFalse);
    expect(slot.release(b), isFalse);
    expect(slot.revision, first);
    slot
      ..activate(b)
      ..activate(a);
    expect(slot.revision, first + 2);
    expect(slot.owner, same(a));
    expect(slot.release(a), isTrue);
    expect(slot.owner, isNull);
    expect(slot.revision, first + 3);
  });

  test('repeated attachment and unrelated release never revoke the owner', () {
    expect(media.activate(a), isFalse);
    expect(media.release(b), isFalse);
    expect(media.owner, same(a));
    expect(media.activate(b), isTrue);
    expect(media.release(a), isFalse);
    expect(media.owner, same(b));
    expect(media.release(b), isTrue);
    expect(media.owner, isNull);
  });

  test('resume waits for asynchronous pause and can only run once', () async {
    final paused = media.interrupt();
    expect(media.interrupt(), isNull);
    final first = media.endInterruption(resume: true);
    final second = media.endInterruption(resume: true);
    expect(events, ['interrupt video']);
    pause.complete();
    await paused;
    await first;
    await second;
    expect(events, ['interrupt video', 'play video']);
    expect(playing, isTrue);
  });

  for (final reason in [
    'manual',
    'switched',
    'decoder',
    'released',
    'unknown',
  ]) {
    test('$reason invalidates even a pending automatic resume', () async {
      final paused = media.interrupt();
      final resumed = media.endInterruption(resume: true);
      switch (reason) {
        case 'manual':
          media.forgetInterruption();
        case 'switched':
          media
            ..activate(b)
            ..activate(a);
        case 'decoder':
          decoder = Object();
        case 'released':
          media.release(a);
        case 'unknown':
          await media.endInterruption(resume: false);
      }
      pause.complete();
      await paused;
      await resumed;
      expect(events, ['interrupt video']);
    });
  }

  test(
    'a command survives repeated attachment but not later input or handoff',
    () {
      final first = media.beginCommand(a)!;
      expect(media.beginCommand(b), isNull);
      media.activate(a);
      expect(first(), isTrue);
      final next = media.beginCommand(a)!;
      expect(first(), isFalse);
      expect(next(), isTrue);
      media
        ..activate(b)
        ..activate(a);
      expect(next(), isFalse);
      final restarted = media.beginCommand(a)!;
      decoder = Object();
      expect(restarted(), isFalse);
    },
  );

  test('an interruption invalidates pending focus and a manual pause prevents restart', () async {
    final start = media.beginCommand(a)!;
    final paused = media.interrupt();
    expect(start(), isFalse);
    final manual = media.beginCommand(a)!;
    pause.complete();
    await paused;
    expect(manual(), isTrue);
    await media.endInterruption(resume: true);
    expect(events, ['interrupt video']);
  });

  test('failure to pause never starts a new playback', () async {
    final off = media.interrupt()!;
    final result = expectLater(off, throwsStateError);
    pause.completeError(StateError('decoder failed'));
    await result;
    await media.endInterruption(resume: true);
    expect(events, ['interrupt video']);
  });

  test('listen mode temporarily takes the commands of its video, even under the same tag', () async {
    final listen = MediaOwner.audio(
      a.tag,
      transport: commands('audio'),
      controls: (
        next: () {},
        previous: () {},
        hasEpisodes: () => false,
      ),
    );
    media.activate(listen);
    await media.transport.pause();
    expect(media.interrupt(), isNull);
    expect(media.release(a), isFalse);
    await media.transport.play();
    media.activate(a);
    expect(media.release(listen), isFalse);
    await media.transport.pause();
    expect(events, ['pause audio', 'play audio', 'pause video']);
  });
}
