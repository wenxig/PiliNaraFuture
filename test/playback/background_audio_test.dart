import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/playback/background_audio.dart';

class _Playback {
  bool enabled = true, eligible = true, pip = false, live = false;
  bool picture = false, media = true, running = true;
  bool failed = false, synchronousFrame = false;
  bool available = true, videoTrack = true;
  int reloads = 0, reopens = 0, settings = 0;
  final events = StreamController<int>.broadcast(sync: true);
  final selection = <bool>[];
  final errors = <Object>[];
  final log = Recording();
  Completer<bool>? reopen;
  bool Function()? valid;

  late final audio = BackgroundAudio(
    enabled: () => enabled,
    eligible: () => eligible,
    inPip: () => pip,
    live: () => live,
    reload: () async {
      reloads++;
    },
    onError: errors.add,
    observe: (op) => log.begin(op, Scene.video),
    output: () => available
        ? (
            changes: events.stream,
            hasPicture: () => picture,
            hasMedia: () => media,
            hasVideoTrack: () => videoTrack,
            canReopen: () => running,
            select: (visible) {
              if (failed) throw StateError('unavailable');
              selection.add(visible);
              if (visible && synchronousFrame) frame();
            },
            restoreSettings: () => settings++,
            reopen: (current) {
              reopens++;
              valid = current;
              return reopen?.future ?? Future.value(true);
            },
          )
        : null,
  );
  void frame() {
    picture = true;
    events.add(1);
  }

  void setPip(bool value) {
    pip = value;
    audio.pipChanged(value);
  }

  Future<void> enter(WidgetTester tester) {
    audio.lifecycle(AppLifecycleState.hidden);
    return tester.pump(const Duration(seconds: 10));
  }

  Future<void> close() async {
    audio.close();
    await events.close();
  }
}

void main() {
  late _Playback p;
  late BackgroundAudio audio;
  setUp(() {
    p = _Playback();
    audio = p.audio;
  });
  tearDown(() => p.close());

  testWidgets('hidden and paused arm once and manual choice wins', (
    tester,
  ) async {
    audio.lifecycle(.hidden);
    await tester.pump(const Duration(seconds: 6));
    audio.lifecycle(.paused);
    await tester.pump(const Duration(milliseconds: 3999));
    expect(p.selection, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(p.selection, [false]);
    expect(audio.automatic, isTrue);
    await audio.toggleManual();
    await audio.toggleManual();
    audio.lifecycle(.resumed);
    p
      ..setPip(true)
      ..setPip(false);
    expect(audio.automatic, isFalse);
    expect(audio.audioOnly.value, isTrue);
    expect(p.selection, [false, true, false]);
    audio.sourceChanged(leavingLive: false);
    expect(audio.audioOnly.value, isTrue);
    await audio.toggleManual();
    expect(audio.audioOnly.value, isFalse);
  });

  testWidgets('manual changes use existing tracks or reload their owner', (
    tester,
  ) async {
    await audio.toggleManual();
    expect(p.selection, [false]);
    audio.lifecycle(.paused);
    await tester.pump(const Duration(seconds: 12));
    audio.lifecycle(.resumed);
    expect(audio.audioOnly.value, isTrue);
    await audio.toggleManual();
    expect(p.selection, [false, true]);
    expect(p.settings, 1);
    expect(p.reloads, 0);
    await audio.toggleManual();
    p.videoTrack = false;
    await audio.toggleManual();
    expect(p.selection, [false, true, false]);
    expect(p.reloads, 1);
    expect(audio.audioOnly.value, isFalse);
    p.available = false;
    await audio.toggleManual();
    expect(audio.audioOnly.value, isFalse);
    p
      ..available = true
      ..failed = true;
    await audio.toggleManual();
    expect(audio.audioOnly.value, isFalse);
    expect(p.errors.single, isA<StateError>());
  });

  testWidgets(
    'a synchronous first frame completes without waiting four seconds',
    (tester) async {
      p.synchronousFrame = true;
      await p.enter(tester);
      audio
        ..lifecycle(.resumed)
        ..lifecycle(.resumed);
      await tester.pump();
      expect(p.selection, [false, true]);
      expect(p.events.hasListener, isFalse);
      expect(p.settings, 1);
      expect(audio.suppressBuffering.value, isFalse);
      expect(audio.automatic, isFalse);
      expect(p.log.report().spans.single.outcome, Outcome.success);
      await tester.pump(const Duration(seconds: 12));
      expect((p.reopens, p.reloads), (0, 0));
    },
  );

  testWidgets(
    'a stale video size cannot finish a restore and a pause forbids another open',
    (tester) async {
      p.picture = true;
      await p.enter(tester);
      audio.lifecycle(.resumed);
      expect(audio.suppressBuffering.value, isTrue);
      await tester.pump(const Duration(seconds: 3));
      expect(audio.suppressBuffering.value, isTrue);
      p.running = false;
      await tester.pump(const Duration(seconds: 1));
      expect(p.events.hasListener, isFalse);
      expect((p.reopens, p.reloads), (0, 0));
      expect(audio.suppressBuffering.value, isFalse);
    },
  );

  testWidgets(
    'wait for track, reopen the same source, then reload only as a last resort',
    (tester) async {
      await p.enter(tester);
      audio.lifecycle(.resumed);
      await tester.pump(const Duration(seconds: 4));
      expect((p.reopens, p.reloads), (1, 0));
      expect(p.settings, 2);
      expect(p.events.hasListener, isTrue);
      await tester.pump(const Duration(seconds: 4));
      expect((p.reopens, p.reloads), (1, 1));
      expect(p.events.hasListener, isFalse);
      expect(audio.audioOnly.value, isFalse);
      expect(audio.suppressBuffering.value, isFalse);
      expect(audio.automatic, isFalse);
    },
  );

  testWidgets(
    'a stream error uses the next recovery step and stops at the first new frame',
    (tester) async {
      await p.enter(tester);
      audio.lifecycle(.resumed);
      p.events.addError(StateError('decoder changed'));
      await tester.pump();
      expect(p.reopens, 1);
      p.frame();
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));
      expect(p.reloads, 0);
      expect(audio.automatic, isFalse);
      expect(p.events.hasListener, isFalse);
    },
  );

  testWidgets(
    'handoff during reopen revokes both the callback and follow-up commands',
    (tester) async {
      final command = p.reopen = Completer<bool>();
      await p.enter(tester);
      audio.lifecycle(.resumed);
      await tester.pump(const Duration(seconds: 4));
      expect(p.valid!(), isTrue);
      audio.handoff();
      expect(p.valid!(), isFalse);
      command.complete(true);
      await tester.pump();
      expect(audio.automatic, isFalse);
      expect(p.log.report().spans.single.outcome, Outcome.cancelled);
      expect(p.selection, [false, true]);
      expect((p.settings, p.reloads), (1, 0));
      expect(p.events.hasListener, isFalse);
    },
  );

  testWidgets(
    'switching apps during recovery reasserts audio for that same decoder only',
    (tester) async {
      final command = p.reopen = Completer<bool>();
      await p.enter(tester);
      audio.lifecycle(.resumed);
      await tester.pump(const Duration(seconds: 4));
      audio.lifecycle(.paused);
      expect(audio.audioOnly.value, isTrue);
      command.complete(true);
      await tester.pump();
      expect(p.selection, [false, true, false, false]);
      p.synchronousFrame = true;
      audio.lifecycle(.resumed);
      await tester.pump();
      expect(audio.audioOnly.value, isFalse);
      expect(audio.automatic, isFalse);
      expect(p.reloads, 0);
    },
  );

  testWidgets(
    'PiP keeps video, restores existing automatic audio, and restarts the delay on exit',
    (tester) async {
      audio.lifecycle(.paused);
      await tester.pump(const Duration(seconds: 8));
      p.setPip(true);
      await tester.pump(const Duration(seconds: 16));
      expect(p.selection, isEmpty);
      p.setPip(false);
      await tester.pump(const Duration(seconds: 9));
      expect(p.selection, isEmpty);
      await tester.pump(const Duration(seconds: 1));
      expect(audio.audioOnly.value, isTrue);
      p.setPip(true);
      audio.lifecycle(.hidden);
      p.frame();
      await tester.pump();
      expect(p.selection, [false, true]);
      expect(audio.audioOnly.value, isFalse);
      p.setPip(false);
      await tester.pump(const Duration(seconds: 9));
      audio.lifecycle(.resumed);
      await tester.pump(const Duration(seconds: 2));
      expect(p.selection, [false, true]);
    },
  );

  testWidgets(
    'live switches reload their own owner and never switch a VOD track',
    (tester) async {
      p.live = true;
      await p.enter(tester);
      expect(p.reloads, 1);
      expect(audio.automatic, isTrue);
      audio
        ..sourceChanged(leavingLive: false)
        ..lifecycle(.resumed);
      await tester.pump();
      expect(p.reloads, 2);
      expect(p.selection, isEmpty);
      expect(audio.automatic, isFalse);
      await audio.toggleManual();
      expect(p.reloads, 3);
      audio.sourceChanged(leavingLive: true);
      expect(audio.audioOnly.value, isFalse);
    },
  );

  testWidgets(
    'a replaced audio source requires its owner to load video again',
    (tester) async {
      await p.enter(tester);
      audio.sourceChanged(leavingLive: false);
      expect(audio.audioOnly.value, isTrue);
      audio.lifecycle(.resumed);
      await tester.pump();
      expect(p.selection, [false]);
      expect((p.reopens, p.reloads), (0, 1));
    },
  );

  testWidgets(
    'settings, eligibility and source are rechecked before entering',
    (tester) async {
      audio.lifecycle(.paused);
      p.eligible = false;
      await tester.pump(const Duration(seconds: 10));
      p.eligible = true;
      audio.lifecycle(.paused);
      p.enabled = false;
      audio.settingsChanged();
      p.enabled = true;
      await tester.pump(const Duration(seconds: 10));
      audio
        ..lifecycle(.hidden)
        ..sourceChanged(leavingLive: false);
      await tester.pump(const Duration(seconds: 10));
      p.available = false;
      await p.enter(tester);
      expect(p.selection, isEmpty);
      p.available = true;
      await p.enter(tester);
      p.enabled = false;
      audio.settingsChanged();
      p.frame();
      await tester.pump();
      expect(p.selection, [false, true]);
      expect(audio.automatic, isFalse);
    },
  );

  testWidgets(
    'decoder rejection reverts the UI and shutdown cancels outstanding waits',
    (tester) async {
      p.failed = true;
      await p.enter(tester);
      expect(audio.audioOnly.value, isFalse);
      expect(p.errors.single, isA<StateError>());
      p.failed = false;
      await p.enter(tester);
      audio.lifecycle(.resumed);
      expect(p.events.hasListener, isTrue);
      audio
        ..lifecycle(.detached)
        ..close();
      p.frame();
      await tester.pump();
      expect(p.events.hasListener, isFalse);
      expect(audio.suppressBuffering.value, isFalse);
      expect(audio.audioOnly.value, isFalse);
      await p.enter(tester);
      expect(p.selection, [false, true]);
    },
  );
}
