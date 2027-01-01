import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/danmaku/application/likes.dart';

void main() {
  late List<List<int>> reads;
  late DanmakuLikeWindow likes;
  late List<VideoDanmaku> items;
  late Completer<LikeStats> first;
  late int enumerated;
  late List<Object> errors;
  int? account;
  setUp(() {
    reads = [];
    errors = [];
    enumerated = 0;
    account = 1;
    items = List.generate(
      230,
      (i) => VideoDanmaku(cid: 7, account: 1, id: i, mid: 'user'),
    );
    likes = DanmakuLikeWindow(
      viewer: () => account,
      itemsAt: (tick) sync* {
        if (tick == 5) {
          for (var i = 0; i < 116; i++) {
            enumerated++;
            yield items[i];
            if (i == 32) yield items[i];
          }
        } else if (tick == 150 || tick == 350) {
          yield items[tick == 150 ? 118 : 119];
        }
      },
      fetch: (ids) async {
        reads.add(ids.toList());
        if (reads.length == 1) {
          first = Completer();
          return first.future;
        }
        return {for (final id in ids) id: (liked: true, count: 7)};
      },
      onError: (error, trace) => errors.add(error),
    );
  });
  tearDown(() => likes.close());

  testWidgets('load lazily, limit batches and keep a newer local action', (
    tester,
  ) async {
    likes
      ..move(0)
      ..move(4);
    expect(enumerated, 51);
    expect(reads.single, List.generate(50, (i) => i + 1));
    items[2].setLike(false, 91);
    first.complete({1: (liked: true, count: 5), 2: (liked: true, count: 7)});
    await tester.pump();
    expect(items[1].isLike, true);
    expect(items[2].like, 91);
    expect(items[2].isLike, false);
    expect(reads.map((r) => r.length), [50, 50, 15]);
    likes.move(10);
    expect(reads, hasLength(3));
  });
  testWidgets(
    'a seek replaces queued scans without allocating skipped metadata',
    (tester) async {
      likes
        ..move(0)
        ..move(130)
        ..move(320);
      expect(reads, hasLength(1));
      first.complete({});
      await tester.pump();
      expect(reads, hasLength(2));
      expect(reads.last, [119]);
      expect(enumerated, 51);
      expect(items[119].like, 7);
    },
  );
  testWidgets('same tick after a reload refreshes missing values only', (
    tester,
  ) async {
    likes.move(150);
    first.complete({});
    await tester.pump();
    likes
      ..invalidate()
      ..move(150);
    await tester.pump();
    expect(items[118].isLike, true);
    likes
      ..invalidate()
      ..move(150);
    await tester.pump();
    expect(reads, hasLength(2));
  });
  testWidgets('ignore stale account even when the viewer logs back in', (
    tester,
  ) async {
    likes.move(0);
    account = null;
    likes.move(2);
    account = 3;
    likes.move(130);
    first.complete({1: (liked: true, count: 19)});
    await tester.pump();
    expect(items[1].hasLikeStats, false);
    expect(reads.last, [118]);
  });
  testWidgets(
    'on error continue only with latest request and suppress late updates',
    (tester) async {
      likes
        ..move(0)
        ..move(130);
      first.completeError(StateError('offline'));
      await tester.pump();
      expect(errors.single, isStateError);
      expect(items[118].isLike, true);
      likes
        ..close()
        ..move(320);
      expect(reads, hasLength(2));
    },
  );
  testWidgets('a disposed layer cannot change the active layer', (
    tester,
  ) async {
    likes
      ..move(0)
      ..close();
    first.complete({1: (liked: true, count: 13)});
    await tester.pump();
    expect(items[1].hasLikeStats, false);
    expect(reads, hasLength(1));
  });
}
