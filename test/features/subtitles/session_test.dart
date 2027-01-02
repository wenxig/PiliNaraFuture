import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/subtitles/application/library.dart';
import 'package:pilinarafuture/features/subtitles/application/session.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';

void main() {
  final a = Subtitle(id: 1, lan: 'a', subtitleUrl: 'a');
  final b = Subtitle(id: 2, lan: 'b', subtitleUrl: 'b');
  final c = Subtitle(id: 3, lan: 'c', subtitleUrl: 'c');
  late SubtitleSession session;
  late SubtitleLibrary library;
  late Object decoder;
  final requests = <String, Completer<List<Object?>?>>{};
  final calls = <(String?, bool)>[];
  final errors = <Type>[];
  late Future<void> Function(String?) prepare;
  int writing = 0;
  void cache(Subtitle track) =>
      library.remember(track, SubtitleAsset.vtt(track.lan));
  setUp(() {
    requests.clear();
    calls.clear();
    errors.clear();
    decoder = Object();
    prepare = (_) async {};
    library = SubtitleLibrary(
      body: (url, {cancelToken}) => (requests[url] ??= Completer()).future,
      bytes: (_) async => null,
    );
    session = SubtitleSession(
      library: library,
      output: () {
        final current = decoder;
        return (
          current: () => identical(decoder, current),
          write: (track, {required secondary}) async {
            final language = track?.language;
            calls.add((language, secondary));
            expect(++writing, 1);
            try {
              await prepare(language);
            } finally {
              writing--;
            }
          },
        );
      },
      failed: errors.add,
    );
  });
  tearDown(() {
    expect(writing, 0);
    session.reset();
  });
  Future<void> start() async {
    session.beginDiscovery();
    await session.offer([a, b, c], prefer: (_) => false);
    calls.clear();
  }

  test(
    'the menu and controls follow either installed lane, not discovery',
    () async {
      expect(session.active, isFalse);
      await start();
      cache(b);
      await session.select(2, secondary: true);
      expect(session.primary.peek(), 0);
      expect(session.active, isTrue);
      await session.select(0);
      expect(session.active, isTrue);
      await session.select(0, secondary: true);
      expect(session.active, isFalse);
      await session.select(2);
      expect(session.active, isTrue);
      session.reset();
      expect(session.active, isFalse);
    },
  );

  test('a later disable wins over an older lookup or late failure', () async {
    await start();
    final earlier = session.select(1);
    await session.select(0);
    requests['a']!.completeError(StateError('private'));
    await earlier;
    expect(calls, [(null, false)]);
    expect(errors, isEmpty);
    expect(session.primary.peek(), 0);
  });
  test('the two lanes resolve independently and promotion removes the secondary first', () async {
    await start();
    cache(b);
    cache(c);
    final initial = session.select(1);
    await session.select(2, secondary: true);
    await session.select(2);
    requests['a']!.complete([]);
    await initial;
    expect(calls, [('b', true), (null, true), ('b', false)]);
    expect(session.primary.peek(), 2);
    expect(session.secondary.peek(), 0);
    await session.select(2, secondary: true);
    await session.select(3, secondary: true);
    calls.clear();
    await session.restore();
    expect(calls, [('b', false), ('c', true)]);
    expect(session.secondary.peek(), 3);
  });
  test(
    'a delayed system volume reading never overrides a manual selection',
    () async {
      final muted = Completer<bool>();
      cache(a);
      cache(b);
      final initial = session.offer([a, b], prefer: (_) => muted.future);
      await session.select(2);
      muted.complete(true);
      await initial;
      expect(calls, [('b', false)]);
      expect(session.primary.peek(), 2);
    },
  );
  test(
    'a local import remains selected when a catalog arrives afterwards',
    () async {
      await session.add(c, const SubtitleAsset.vtt('manual'));
      await session.offer([a, b], prefer: (_) => true);
      expect(session.tracks, [c, a, b]);
      expect(calls, [('c', false)]);
    },
  );
  test(
    'an old native command cannot overlap its replacement, even after an error',
    () async {
      await start();
      cache(a);
      cache(b);
      final started = Completer<void>();
      final gate = Completer<void>();
      prepare = (language) async {
        if (language != 'a') return;
        started.complete();
        await gate.future;
        throw StateError('sensitive');
      };
      final old = session.select(1);
      await started.future;
      final next = session.select(2);
      gate.complete();
      await Future.wait([old, next]);
      expect(calls, [('a', false), ('b', false)]);
      expect(errors, isEmpty);
      expect(session.primary.peek(), 2);
      await session.select(4);
      expect(calls, hasLength(2));
    },
  );
  test('a decoder replacement or a reset rejects an earlier result even if the track object is reused', () async {
    await start();
    final old = session.select(1);
    decoder = Object();
    requests['a']!.complete([]);
    await old;
    expect(calls, isEmpty);
    final late = session.select(2, secondary: true);
    session.reset();
    await start();
    requests['b']!.complete([]);
    await late;
    expect(calls, isEmpty);
    expect(session.secondary.peek(), 0);
  });
  test('the primary has priority over simultaneous selections of the same language', () async {
    await start();
    final second = session.select(1, secondary: true);
    final first = session.select(1);
    requests['a']!.complete([]);
    await Future.wait([second, first]);
    expect(session.primary.peek(), 1);
    expect(session.secondary.peek(), 0);
    expect(calls, isNot(contains(('a', true))));
  });
  test('a failed selection leaves the installed track and reports only its error type', () async {
    await start();
    cache(b);
    await session.select(2);
    final old = session.select(1);
    requests['a']!.completeError(StateError('sensitive'));
    await old;
    expect(errors, [StateError]);
    expect(session.primary.peek(), 2);
  });
}
