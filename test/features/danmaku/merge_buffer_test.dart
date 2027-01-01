import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/application/merge_buffer.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/merge_output.dart';

typedef _Call = (int, List<int>, List<int>, int?);

void main() {
  List<DanmakuElem> rows(List<int> ms) =>
      ms.map((n) => DanmakuElem(progress: n)).toList();
  List<int> times(List<DanmakuElem> items) =>
      items.map((e) => e.progress).toList();
  late List<_Call> calls;
  late List<int> output;
  late List<Object> errors;
  late DanmakuMergeBuffer buffer;
  int? last;
  Completer<void>? gate;
  bool failMerge = false;
  setUp(() {
    last = null;
    gate = null;
    failMerge = false;
    calls = [];
    output = [];
    errors = [];
    buffer = DanmakuMergeBuffer(
      windowMs: 1000,
      terminal: (i) => i == last,
      onError: (e, t) => errors.add(e),
      publish: (items) => output.addAll(times(items)),
      merge: (i, items, next, cutoff) async {
        calls.add((i, times(items), times(next), cutoff));
        if (i == 0 && gate != null) await gate!.future;
        if (failMerge) throw StateError('failed merge');
        return DanmakuMergeSegmentOutput(
          merged: cutoff == null
              ? items
              : items.where((e) => e.progress < cutoff).toList(),
          deferredTail: cutoff == null
              ? []
              : items.where((e) => e.progress >= cutoff).toList(),
        );
      },
    );
  });
  tearDown(() => buffer.close());
  testWidgets(
    'offline seek just after a boundary publishes the tail exactly once',
    (tester) async {
      await buffer.loadFile(rows([359200, 360100, 721000]), 360200);
      expect(buffer.published(0), isFalse);
      expect(buffer.published(1), isTrue);
      buffer
        ..focusFile(1, prefetch: false, previous: true)
        ..focusFile(1, prefetch: false, previous: true);
      await tester.pump();
      expect(buffer.published(0), isTrue);
      expect(output, [360100, 359200]);
      expect(calls.last.$3, [360100]);
    },
  );

  test(
    'publish early, reprocess only a deferred tail with the next prefix',
    () async {
      await buffer.receive(0, rows([4, 359000, 359900]));
      expect(output, [4]);
      await buffer.receive(1, rows([360899, 360900, 360999]));
      expect(calls.map((call) => [call.$1, call.$2, call.$3, call.$4]), [
        [
          0,
          [4, 359000, 359900],
          <int>[],
          359000,
        ],
        [
          0,
          [359000, 359900],
          [360899],
          null,
        ],
        [
          1,
          [360899, 360900, 360999],
          <int>[],
          719000,
        ],
      ]);
      expect(output, [4, 359000, 359900, 360899, 360900, 360999]);
      await buffer.receive(0, rows([55]));
      expect(calls, hasLength(3));
    },
  );

  test('out-of-order final neighbour retains the relevant boundary', () async {
    last = 1;
    await buffer.receive(1, rows([390000, 360005, 360400]));
    await buffer.receive(0, rows([359200]));
    expect(calls.last.$3, [360005]);
    expect(calls.last.$4, isNull);
    expect(output, [390000, 360005, 360400, 359200]);
  });

  test(
    'next response during first pass immediately flushes only deferred data',
    () async {
      gate = Completer();
      final pending = buffer.receive(0, rows([70, 359900]));
      await buffer.receive(1, rows([360220]));
      gate!.complete();
      await pending;
      expect(calls.last.$2, [359900]);
      expect(calls.last.$3, [360220]);
      expect(output, [360220, 70, 359900]);
    },
  );

  test('empty segment and late duration each flush only once', () async {
    await buffer.receive(0, rows([359900]));
    await buffer.receive(1, []);
    await buffer.receive(2, rows([1079999]));
    expect(output, [359900]);
    last = 2;
    buffer
      ..durationChanged()
      ..durationChanged();
    await Future<void>.value();
    expect(output, [359900, 1079999]);
  });

  test(
    'offline playback touches only demanded segments, even in a sparse file',
    () async {
      await buffer.loadFile(rows([0, 359934, 360017, 1800000]), 366000);
      expect(buffer.fileLast, 5);
      expect(output, [360017]);
      buffer
        ..focusFile(0, prefetch: true)
        ..focusFile(0, prefetch: true)
        ..focusFile(2, prefetch: true);
      await Future<void>.value();
      expect(calls.last.$3, [360017]);
      expect(calls, hasLength(2));
      buffer.focusFile(4, prefetch: true);
      await Future<void>.value();
      expect(output, [360017, 0, 359934, 1800000]);
    },
  );

  test(
    'failure after early emission falls back to original tail only',
    () async {
      await buffer.receive(0, rows([38, 359999]));
      failMerge = true;
      await buffer.receive(1, []);
      await buffer.process(0);
      expect(errors.single, isStateError);
      expect(output, [38, 359999]);
    },
  );

  test(
    'close suppresses pending publication, errors and future work',
    () async {
      gate = Completer();
      final pending = buffer.receive(0, rows([9]));
      buffer.close();
      failMerge = true;
      gate!.complete();
      await pending;
      await buffer.receive(1, rows([360002]));
      expect(errors, isEmpty);
      expect(output, isEmpty);
      expect(calls, hasLength(1));
    },
  );
}
