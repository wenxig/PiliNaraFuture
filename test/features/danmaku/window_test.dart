import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/application/segments.dart';
import 'package:pilinarafuture/features/danmaku/application/window.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

void main() {
  DanmakuElem cue(String id, int ms, {int mode = 1}) =>
      DanmakuElem(idStr: id, progress: ms, mode: mode);
  SegmentResult success(List<DanmakuElem> rows) =>
      Success(DmSegMobileReply(elems: rows));
  testWidgets(
    'latest seek wins; archive notifications coalesce even when playback is paused',
    (tester) async {
      final reads = <(int, int)>[];
      final local = Completer<List<DanmakuElem>>();
      final original = Completer<SegmentResult>();
      final seen = <List<String>>[];
      final network = <int>[];
      final window = DanmakuWindow(
        cid: 1,
        durationMs: () => 0,
        archive: (from, to) async {
          reads.add((from, to));
          if (reads.length == 1) return local.future;
          return [cue('local', 810000)];
        },
        segment: (cid, index) async {
          network.add(index);
          if (index == 0) return original.future;
          return success([
            cue('older', 5),
            cue('current', 810000),
            cue('end', 870000),
          ]);
        },
        onChange: (records) => seen.add(records.map((e) => e.idStr).toList()),
        onError: (e, t) => fail(e.toString()),
      );
      addTearDown(window.close);
      window
        ..move(0, lifetimeMs: 8000)
        ..move(180000, lifetimeMs: 8000)
        ..move(811000, lifetimeMs: 8000)
        ..refreshArchive()
        ..refreshArchive();
      await tester.pump();
      expect(seen, [
        ['current'],
      ]);
      local.complete([cue('stale', 100)]);
      original.complete(success([cue('stale', 110)]));
      await tester.pump();
      expect(reads, [(0, 60000), (780000, 870000)]);
      expect(seen, [
        ['current'],
        ['local', 'current'],
      ]);
      expect(network, [0, 0, 2]);
      window.move(819000, lifetimeMs: 11000);
      await tester.pump();
      expect(reads, hasLength(2));
    },
  );
  testWidgets(
    'missing boundary segment retries without losing the successful half and stops on close',
    (tester) async {
      final calls = <int>[];
      final seen = <List<String>>[];
      var first = true;
      final window = DanmakuWindow(
        cid: 2,
        durationMs: () => 720000,
        archive: (_, _) async => [],
        segment: (cid, i) async {
          calls.add(i);
          if (i == 1 && first) return const Failure(null);
          return success([cue('part$i', i == 0 ? 355000 : 361000)]);
        },
        onChange: (items) => seen.add(items.map((e) => e.idStr).toList()),
        onError: (e, t) => fail(e.toString()),
      )..move(355000, lifetimeMs: 3000);
      await tester.pump();
      expect(seen.last, ['part0']);
      first = false;
      await tester.pump(const Duration(seconds: 10));
      expect(seen.last, ['part0', 'part1']);
      first = true;
      window.move(719999, lifetimeMs: 5000);
      await tester.pump();
      expect(calls, [0, 1, 0, 1, 1]);
      window.close();
      await tester.pump(const Duration(seconds: 30));
      expect(calls, hasLength(5));
    },
  );
  testWidgets(
    'slow file is read once and long cues remain available after seeks and lifetime changes',
    (tester) async {
      final source = Completer<List<DanmakuElem>>();
      final reads = <(int, int)>[];
      var calls = 0;
      final seen = <List<String>>[];
      final window =
          DanmakuWindow(
              cid: 3,
              durationMs: () => 100000,
              segment: (_, _) => fail('no network for local media'),
              archive: (a, b) async {
                reads.add((a, b));
                return [];
              },
              file: () {
                calls++;
                return source.future;
              },
              onChange: (rows) => seen.add(rows.map((e) => e.idStr).toList()),
              onError: (e, t) => fail(e.toString()),
            )
            ..move(0, lifetimeMs: 3000)
            ..move(90000, lifetimeMs: 3000);
      source.complete([
        cue('long', 1, mode: 7),
        cue('previous', 50000),
        cue('now', 85000),
      ]);
      await tester.pump();
      expect(seen, [
        ['long', 'now'],
      ]);
      window.move(90000, lifetimeMs: 45000);
      await tester.pump();
      expect(seen.last, ['long', 'previous', 'now']);
      expect(calls, 1);
      expect(reads.last, (45000, 150000));
      window.close();
    },
  );
  testWidgets('closing ignores late failures and cancels both retry timers', (
    tester,
  ) async {
    var errors = 0;
    var loads = 0;
    final last = Completer<List<DanmakuElem>>();
    final window = DanmakuWindow(
      cid: 4,
      durationMs: () => 0,
      segment: (_, _) => fail('local'),
      file: () {
        loads++;
        return Future.error(StateError('file'));
      },
      archive: (_, _) =>
          loads == 0 ? Future.error(StateError('archive')) : last.future,
      onChange: (_) => fail('closed window'),
      onError: (_, _) => errors++,
    )..move(0, lifetimeMs: 3000);
    await tester.pump();
    expect(errors, 2);
    window
      ..refreshArchive()
      ..close();
    last.completeError(StateError('closed'));
    await tester.pump(const Duration(seconds: 20));
    expect((errors, loads), (2, 1));
  });
}
