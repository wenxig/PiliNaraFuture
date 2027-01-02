import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/application/merge_buffer.dart';
import 'package:pilinarafuture/features/danmaku/data/merge/client.dart';
import 'package:pilinarafuture/features/danmaku/data/merge/messages.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/models.dart';
import 'package:pilinarafuture/features/danmaku/domain/merge/pinyin_encoder.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/merge_output.dart';

const _rules = DanmakuMergeConfig(
  enabled: true,
  windowMs: 20000,
  maxDistance: 5,
  maxCosine: 45,
  representativePercent: 20,
  usePinyin: true,
  crossMode: false,
  skipSubtitle: true,
  skipAdvanced: true,
  skipBottom: false,
);

List<DanmakuElem> _segment() => [
  DanmakuElem(progress: 1000, content: '前方高能', mode: 1, idStr: '1'),
  DanmakuElem(progress: 2000, content: '千芳高能', mode: 1, idStr: '2'),
];

void main() {
  final dictionary = File(DanmakuPinyinEncoder.assetPath).readAsStringSync();

  Future<DanmakuMergeSegmentOutput> run(
    DanmakuMergeWorkerClient client,
    int owner, {
    int? cutoff,
  }) => client.mergeSegmentWithCutoff(
    segmentIndex: 0,
    config: _rules,
    currentSegment: _segment(),
    nextSegmentPrefix: const [],
    ownerId: owner,
    cutoffProgress: cutoff,
  );

  test('late dictionary after disposal cannot replace a new worker or complete its requests', () async {
    final reading = Completer<void>();
    final initial = Completer<String>();
    var loads = 0;
    final client = DanmakuMergeWorkerClient(
      dictionaryLoader: (_) {
        if (++loads > 1) return Future.value(dictionary);
        reading.complete();
        return initial.future;
      },
    );
    addTearDown(client.dispose);
    final old = expectLater(run(client, 1), throwsStateError);
    await reading.future;
    await client.dispose();
    await old.timeout(const Duration(seconds: 1));
    expect((await run(client, 2)).merged.single.count, 2);
    initial.completeError(StateError('stale'));
    expect((await run(client, 2)).merged.single.count, 2);
    expect(loads, 2);
  });

  test('cancelling a queued or active owner releases it while a different owner proceeds', () async {
    final started = Completer<void>();
    final loading = Completer<String>();
    final client = DanmakuMergeWorkerClient(
      dictionaryLoader: (_) {
        started.complete();
        return loading.future;
      },
    );
    addTearDown(client.dispose);
    final active = expectLater(run(client, 3), throwsStateError);
    await started.future;
    final queued = expectLater(run(client, 4), throwsStateError);
    final keep = run(client, 5, cutoff: 0);
    client
      ..cancelOwner(4)
      ..cancelOwner(3);
    await Future.wait([active, queued]).timeout(const Duration(seconds: 1));
    for (var i = 6; i < 260; i++) {
      client.cancelOwner(i);
    }
    loading.complete(dictionary);
    final result = await keep;
    expect(result.merged, isEmpty);
    expect(result.deferredTail.map((e) => e.idStr), ['1', '2']);
    expect((await run(client, 5)).merged.single.count, 2);
  });

  test(
    'failed dictionary loads return the untouched records and can be retried',
    () async {
      var loads = 0;
      final client = DanmakuMergeWorkerClient(
        dictionaryLoader: (_) async {
          if (++loads < 3) throw StateError('unavailable');
          return dictionary;
        },
      );
      addTearDown(client.dispose);
      final rows = _segment();
      final output = <DanmakuElem>[];
      final errors = <Object>[];
      final buffer = DanmakuMergeBuffer(
        merge: (index, items, next, cutoff) => client.mergeSegmentWithCutoff(
          segmentIndex: index,
          config: _rules,
          currentSegment: items,
          nextSegmentPrefix: next,
          cutoffProgress: cutoff,
        ),
        windowMs: _rules.windowMs,
        terminal: (_) => true,
        onError: (e, _) => errors.add(e),
        publish: output.addAll,
      );
      addTearDown(buffer.close);
      await client.warmUp();
      await buffer.receive(0, rows);
      expect(errors.single, isStateError);
      expect(output, orderedEquals(rows));
      expect(output.first, same(rows.first));
      expect((await run(client, 6)).merged.single.count, 2);
      expect(rows.every((row) => row.count == 0), isTrue);
      expect(loads, 3);
    },
  );

  test('packed columns handle zero values, overlapping text, offsets and empty tails', () {
    for (final n in [0, 1, 7, 16387]) {
      final indices = Int32List.fromList(List.generate(n, (i) => i * 11));
      final counts = Int32List.fromList(List.generate(n, (i) => i % 17));
      final texts = List.generate(n, (i) => i.isEven ? '试验行🍎' : null);
      final input = DanmakuColumnarInput(
        currentCount: n,
        progresses: indices,
        modes: Uint8List.fromList(counts),
        flags: Uint8List.fromList(List.generate(n, (i) => i & 3)),
        contents: texts.map((s) => s ?? '').toList(),
      );
      final unpacked = MergeTask(_rules, input, 0).unpack();
      expect(unpacked.progresses, input.progresses);
      expect(unpacked.modes, input.modes);
      expect(unpacked.flags, input.flags);
      expect(unpacked.contents, input.contents);
      final output = MergedColumns(
        DanmakuColumnarResult(
          repIndices: indices,
          counts: counts,
          overrideContents: texts,
          tailIndices: Int32List(0),
        ),
      ).unpack();
      expect(output.repIndices, indices);
      expect(output.counts, counts);
      expect(output.overrideContents, texts);
      expect(output.tailIndices, isEmpty);
    }
  });
}
