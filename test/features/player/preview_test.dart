import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/player/application/preview.dart';

final class _Player implements PreviewPlayer<int> {
  _Player(this.surface);
  @override
  final int surface;
  final events = <String>[];
  final waiting = <String, Completer<void>>{};
  bool failClose = false;
  bool active = false, closed = false;

  Future<void> run(String step) async {
    if (closed) throw StateError('command after close');
    expect(active, isFalse, reason: step);
    active = true;
    try {
      events.add(step);
      await waiting.remove(step)?.future;
    } finally {
      active = false;
    }
  }

  @override
  Future<void> openPaused(String url) => run('open $url');
  @override
  Future<void> mute(bool muted) => run('mute $muted');
  @override
  Future<void> play() => run('play');
  @override
  Future<void> pause() => run('pause');
  @override
  Future<void> dispose() async {
    await run('close');
    closed = true;
    if (failClose) throw StateError('platform closed');
  }
}

Future<void> _drain() => Future<void>.delayed(Duration.zero);

void main() {
  late List<_Player> players;
  late List<int?> visible;
  late PreviewSession<int> preview;

  setUp(() {
    visible = [];
    players = [];
    preview = PreviewSession<int>(
      publish: visible.add,
      create: () async {
        final player = _Player(players.length + 1);
        players.add(player);
        return player;
      },
    );
  });

  tearDown(() async {
    await preview.close();
    for (final player in players) {
      expect(player.closed, isTrue);
      expect(player.events.where((e) => e == 'close'), hasLength(1));
    }
  });

  test('one output for adjacent live photos and none on a still', () async {
    await preview.select('A');
    await preview.select('B');
    expect(players, hasLength(1));
    expect(players.first.events, [
      'open A',
      'mute false',
      'play',
      'pause',
      'open B',
      'play',
    ]);
    expect(visible, [1, null, 1]);
    await preview.select(null);
    expect(players.first.closed, isTrue);
    expect(visible.last, isNull);
    await preview.select('C');
    expect(players, hasLength(2));
    expect(visible.last, 2);
  });

  test(
    'defer creation in background and restore the requested sound before play',
    () async {
      await preview.setForeground(false);
      await preview.select('A');
      await preview.setMuted(true);
      expect(players, isEmpty);
      await preview.setForeground(true);
      final player = players.single;
      expect(player.events, ['open A', 'mute true', 'play']);
      await preview.setForeground(false);
      await preview.setForeground(false);
      await preview.setMuted(false);
      await preview.setForeground(true);
      expect(player.events.skip(3), ['pause', 'mute false', 'play']);
      expect(visible, [1]);
    },
  );

  test(
    'the latest page takes over even when its URL equals the first',
    () async {
      await preview.select('initial');
      final player = players.single;
      final gate = player.waiting['open A'] = Completer<void>();
      final first = preview.select('A');
      await _drain();
      expect(player.active, isTrue);
      final skip = preview.select('B');
      final last = preview.select('A');
      gate.complete();
      await Future.wait([first, skip, last]);
      expect(player.events.skip(3), ['pause', 'open A', 'play']);
      expect(visible, [1, null, 1]);
    },
  );

  test('a background event during load prevents late autoplay', () async {
    await preview.select('first');
    final player = players.single;
    final gate = player.waiting['open next'] = Completer<void>();
    final next = preview.select('next');
    await _drain();
    final pause = preview.setForeground(false);
    gate.complete();
    await Future.wait([next, pause]);
    expect(player.events.last, 'open next');
    await preview.setForeground(true);
    expect(player.events.last, 'play');
    expect(player.events.where((e) => e == 'open next'), hasLength(1));
  });

  test('do not publish or open a player created after disposal', () async {
    await preview.close();
    final gate = Completer<PreviewPlayer<int>>();
    final player = _Player(1);
    players.add(player);
    preview = PreviewSession<int>(
      create: () => gate.future,
      publish: visible.add,
    );
    final start = preview.select('clip');
    await _drain();
    final closing = preview.close();
    expect(identical(closing, preview.close()), isTrue);
    gate.complete(player);
    await Future.wait([closing, start]);
    await preview.setForeground(true);
    await preview.select('another');
    expect(visible, isEmpty);
    expect(player.events, ['close']);
  });

  test(
    'only dispose after pending play, discard replaced mute and play requests',
    () async {
      await preview.select('A');
      final player = players.single;
      final gate = player.waiting['play'] = Completer<void>();
      final next = preview.select('B');
      await _drain();
      final mute = preview.setMuted(true);
      final close = preview.close();
      expect(player.closed, isFalse);
      gate.complete();
      await Future.wait([close, next, mute]);
      expect(visible, [1, null]);
      expect(player.events.last, 'close');
      expect(player.events, isNot(contains('mute true')));
    },
  );

  test('a failed source releases its audio even if native close fails, then allows retry', () async {
    await preview.select('first');
    final player = players.single..failClose = true;
    final gate = player.waiting['open broken'] = Completer<void>();
    final change = preview.select('broken');
    await _drain();
    gate.completeError(StateError('decoder'));
    await change;
    expect(visible, [1, null]);
    expect(player.closed, isTrue);
    await preview.select('broken');
    expect(visible, [1, null, 2]);
  });

  test('creation errors do not permanently disable live photos', () async {
    await preview.close();
    var starts = 0;
    preview = PreviewSession<int>(
      create: () async {
        if (++starts == 1) throw StateError('platform initialization');
        players.add(_Player(2));
        return players.last;
      },
      publish: visible.add,
    );
    await preview.select('retry');
    expect(visible, isEmpty);
    await preview.select('retry');
    expect(visible, [2]);
  });
}
