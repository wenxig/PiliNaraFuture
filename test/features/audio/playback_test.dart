import 'dart:async';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/audio/application/playback.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/features/audio/application/source.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/playback/session.dart';

void main() {
  const initial = ListenSource('original', browser: true);
  const position = Duration(seconds: 41);
  final rows = [
    for (final id in [1, 2, 3])
      DetailItem(item: PlayItem(oid: Int64(id), itemType: 1)),
  ];
  final lookups = <(Int64, Completer<LoadingState<ListenSource>>)>[];
  final opens = <(String, Duration?)>[];
  final ready = <(String, bool)>[];
  final failures = <Failure>[];
  final broken = <String>{};
  final gates = <String, Completer<void>>{};
  late AudioQueue queue;
  late AudioPlayback audio;
  late bool playing;
  late int plays;
  late int inFlight;

  setUp(() async {
    playing = false;
    inFlight = plays = 0;
    lookups.clear();
    opens.clear();
    ready.clear();
    failures.clear();
    broken.clear();
    gates.clear();
    queue = AudioQueue(
      initial: AudioTrack(oid: Int64.ONE, subId: [Int64.ONE], itemType: 1),
      read: (_) async => Success(PlaylistResp(list: rows)),
      present: (_) {},
      failed: failures.add,
    );
    await queue.reload();
    audio = AudioPlayback(
      queue: queue,
      session: PlaybackSession(),
      resolve: (track) {
        final lookup = Completer<LoadingState<ListenSource>>();
        lookups.add((track.oid, lookup));
        return lookup.future;
      },
      position: () => position,
      playing: () => playing,
      prepare: (load, source, start) async {
        expect(audio.replacing, isTrue);
        expect(++inFlight, 1);
        playing = false;
        opens.add((source.url, start));
        try {
          await gates[source.url]?.future;
        } finally {
          inFlight--;
        }
        if (broken.contains(source.url)) throw StateError('sensitive');
      },
      ready: (source, {required changed}) => ready.add((source.url, changed)),
      play: () async {
        playing = true;
        plays++;
      },
      failed: failures.add,
    );
  });
  tearDown(() {
    expect(inFlight, 0);
    audio.close();
  });

  Future<void> start() => audio.start(source: initial);
  Future<void> next(int index) => audio.select(queue.choose(rows[index])!);
  void resolve(String url) =>
      lookups.last.$2.complete(Success(ListenSource(url)));
  test(
    'latest request wins; a late URL cannot open or change the current track',
    () async {
      await start();
      final b = next(1), c = next(2);
      expect(lookups.map((m) => m.$1.toInt()), [2, 3]);
      resolve('c');
      await c;
      lookups.first.$2.complete(const Success(ListenSource('b')));
      await b;
      expect(opens, [('original', null), ('c', null)]);
      expect(ready, [('original', false), ('c', true)]);
      expect(queue.current.oid.toInt(), 3);
      expect(plays, 2);
    },
  );

  test('native failure restores the old source at the exact position and never forwards error text', () async {
    await start();
    broken.add('b');
    final b = next(1);
    resolve('b');
    await b;
    expect(opens, [('original', null), ('b', null), ('original', position)]);
    expect(ready, [('original', false), ('original', false)]);
    expect(queue.current.oid.toInt(), 1);
    expect(queue.changing, isFalse);
    expect(failures.single.errMsg, isNull);
    expect(plays, 2);
  });

  test('a cancelled native open followed by failed lookup recovers the first source, preserving an explicit pause', () async {
    await start();
    final pending = gates['b'] = Completer<void>();
    final b = next(1);
    resolve('b');
    await Future<void>.delayed(Duration.zero);
    expect(audio.replacing, isTrue);
    final c = next(2);
    audio.command(false);
    lookups.last.$2.complete(const Failure('offline'));
    await Future<void>.delayed(Duration.zero);
    expect(opens.length, 2);
    pending.complete();
    await Future.wait([b, c]);
    expect(opens.last, ('original', position));
    expect(playing, isFalse);
    expect(queue.current.oid.toInt(), 1);
    expect(plays, 1);
    expect(failures.single.errMsg, 'offline');
  });

  test('pause during URL lookup suppresses autoplay without blocking the new selection', () async {
    await start();
    final b = next(1);
    audio.command(false);
    resolve('b');
    await b;
    expect(queue.current.oid.toInt(), 2);
    expect(plays, 1);
    expect(playing, isFalse);
  });

  test(
    'a first-load failure and retry preserve the original resume position',
    () async {
      final opening = audio.start(start: position);
      lookups.last.$2.complete(const Failure('offline'));
      await opening;
      expect(audio.needsRetry, isTrue);
      final retry = audio.retry();
      resolve('a');
      await retry;
      expect(audio.needsRetry, isFalse);
      expect(opens, [('a', position)]);
      expect(plays, 1);
    },
  );

  test(
    'closing during a native open cannot publish, play, or start a recovery',
    () async {
      await start();
      final pending = gates['b'] = Completer<void>();
      final b = next(1);
      resolve('b');
      await Future<void>.delayed(Duration.zero);
      audio.close();
      pending.completeError(StateError('late'));
      await b;
      expect(opens.length, 2);
      expect(plays, 1);
      expect(ready, [('original', false)]);
      expect(failures, isEmpty);
    },
  );
}
