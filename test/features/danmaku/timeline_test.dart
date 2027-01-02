import 'dart:math';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';

void main() {
  const options = DanmakuOption(duration: 5, staticDuration: 2);
  test('incremental cursor matches full scan through pauses and seeks', () {
    final random = Random(951);
    final items =
        List.generate(
          1536,
          (i) => DanmakuElem(
            idStr: '$i',
            progress: random.nextInt(24000),
            mode: 1 + random.nextInt(6),
            content: 'repeat',
          ),
        )..sort((a, b) {
          final order = a.progress.compareTo(b.progress);
          return order == 0 ? a.idStr.compareTo(b.idStr) : order;
        });
    final timeline = CueTimeline(options)
      ..replace([
        ...items,
        ...items.take(200),
        DanmakuElem(mode: 4, content: 'missing ID'),
        DanmakuElem(idStr: 'invalid', mode: 7, content: 'invalid'),
      ]);
    for (final ms in [
      for (var t = 0; t <= 30000; t += 41) t,
      for (var i = 0; i < 80; i++) random.nextInt(30000),
      for (var t = 25000; t >= 0; t -= 57) t,
      for (var i = 0; i < 300; i++) 12000 + random.nextInt(150),
    ]) {
      timeline.advance(ms);
      expect(
        timeline.active.map((e) => e.id),
        orderedEquals(
          items
              .where((e) {
                final duration = e.mode == 4 || e.mode == 5 ? 2000 : 5000;
                return ms >= e.progress && ms < e.progress + duration;
              })
              .map(danmakuId),
        ),
        reason: 'at $ms',
      );
      expect(timeline.advance(ms), isFalse);
    }
  });

  test('rewinding a dense set only changes the plan at its boundaries', () {
    final timeline = CueTimeline(options)
      ..replace(
        List.generate(
          5000,
          (i) => DanmakuElem(
            idStr: '$i',
            progress: 30000,
            mode: 1,
          ),
        ),
      );
    expect(timeline.advance(34999), isTrue);
    for (final t in [34990, 34000, 31000, 31001, 30000]) {
      expect(timeline.advance(t), isFalse);
      expect(timeline.active, hasLength(5000));
    }
    expect(timeline.advance(29999), isTrue);
    expect(timeline.active, isEmpty);
    expect(timeline.advance(30000), isTrue);
    expect(timeline.advance(35000), isTrue);
    expect(timeline.active, isEmpty);
    expect(timeline.advance(34999), isTrue);
    expect(timeline.active, hasLength(5000));
  });

  test('a removed fixed cue reappears even with an older scrolling cue', () {
    for (final initial in [1500, 2500, 3100]) {
      final timeline = CueTimeline(options)
        ..replace([
          DanmakuElem(idStr: 's', progress: 1000, mode: 1),
          DanmakuElem(idStr: 'a', progress: 500, mode: 4),
          DanmakuElem(idStr: 'b', progress: 800, mode: 5),
        ])
        ..advance(initial)
        ..advance(3100);
      expect(timeline.active.single.id, 's');
      expect(timeline.advance(2800), isFalse);
      expect(timeline.advance(2799), isTrue);
      expect(timeline.active.map((c) => c.id), ['b', 's']);
      expect(timeline.advance(2500), isFalse);
      expect(timeline.advance(2499), isTrue);
      expect(timeline.active.map((c) => c.id), ['a', 'b', 's']);
    }
  });

  test('a seek must account for expirations in the skipped prefix', () {
    final timeline = CueTimeline(options)
      ..replace([
        DanmakuElem(idStr: 'old', progress: 1000, mode: 1),
        DanmakuElem(idStr: 'next', progress: 12000, mode: 1),
      ])
      ..advance(10000);
    expect(timeline.active, isEmpty);
    expect(timeline.advance(6000), isFalse);
    expect(timeline.advance(5999), isTrue);
    expect(timeline.active.single.id, 'old');
    timeline.replace([]);
    expect(timeline.advance(5990), isTrue);
    expect(timeline.active, isEmpty);
  });

  test('lookahead is reset independently of a reused plan', () {
    final timeline = CueTimeline(options)
      ..replace([
        DanmakuElem(idStr: 'now', progress: 200, mode: 1),
        DanmakuElem(idStr: 'future', progress: 700, mode: 1),
      ])
      ..advance(500);
    expect(timeline.nextBefore(950)?.id, 'future');
    expect(timeline.advance(450, retainLookahead: true), isFalse);
    expect(timeline.nextBefore(950), isNull);
    expect(timeline.advance(420), isFalse);
    expect(timeline.nextBefore(950)?.id, 'future');
  });

  test(
    'lookahead moves past the first batch and resets on seek and replacement',
    () {
      final items = List.generate(
        21,
        (i) => DanmakuElem(idStr: '$i', progress: 465, mode: 1),
      );
      final timeline = CueTimeline(options)
        ..replace(items)
        ..advance(320);
      expect(timeline.nextBefore(460), isNull);
      final ahead = <String>{};
      for (var i = 0; i < 4; i++) {
        timeline.advance(320 + i);
        for (var j = 0; j < 8; j++) {
          final next = timeline.nextBefore(500);
          if (next != null) expect(ahead.add(next.id), isTrue);
        }
      }
      expect(ahead, unorderedEquals(items.map(danmakuId)));
      expect(timeline.active, isEmpty);
      expect(timeline.advance(465), isTrue);
      expect(timeline.active, hasLength(items.length));
      expect(timeline.advance(466), isFalse);
      expect(timeline.advance(300), isTrue);
      expect(timeline.nextBefore(600), isNotNull);
      timeline
        ..replace([items.last])
        ..advance(465);
      expect(timeline.active.single.id, '20');
      expect(timeline.advance(5465), isTrue);
      expect(timeline.active, isEmpty);
    },
  );
}
