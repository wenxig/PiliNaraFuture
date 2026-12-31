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
