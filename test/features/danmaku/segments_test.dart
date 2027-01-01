import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/application/segments.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/models/danmaku/segment.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/utils/danmaku_density_trend.dart';

void main() {
  SegmentResult data(int id) =>
      Success(DmSegMobileReply(elems: [DanmakuElem(idStr: '$id')]));
  test('confirmed sends overlay a session without entering the archive or crossing account boundaries', () async {
    var owner = 4;
    final collected = <String>[];
    final segment = DanmakuSegments(
      fetch: (_, _) async => data(1),
      revision: () => owner,
      collect: (_, records) => collected.addAll(records.map(danmakuId)),
    );
    expect(segment.submissions(1), isNull);
    final local = segment.submissions(1, create: true)!;
    VideoDanmaku post(int id, int ms) {
      final receipt = VideoDanmaku(cid: 1, id: id, mid: 'me', account: owner);
      local.add(
        receipt,
        positionMs: ms,
        mode: 1,
        fontSize: 25,
        text: 'same',
        color: 0xffffff,
        colorful: true,
      );
      return receipt;
    }

    final first = post(1, 150);
    post(2, 50);
    post(3, 180);
    post(3, 180);
    expect(local.revision, 3);
    final original = await segment.read(1, 0);
    final remote = [
      DanmakuElem(idStr: '4', progress: 90, content: 'same'),
      DanmakuElem(idStr: '5', progress: 150, content: 'same'),
      ...original.data.elems,
    ];
    Iterable<DanmakuElem> during() =>
        local.during(remote, (startMs: 80, endMs: 150, replace: true));
    expect(during().map(danmakuId), ['4', '1', '5']);
    expect(during().elementAt(1).isSelf, isTrue);
    expect(local.overlay(remote).map(danmakuId), ['2', '1', '3', '4', '5']);
    expect(collected, ['1']);
    expect(original.data.elems.single.isSelf, isFalse);
    first.markRecalled();
    expect(during().map(danmakuId), ['4', '5']);
    expect(local.overlay(remote).map(danmakuId), ['2', '3', '4', '5']);
    expect(segment.submissions(2), isNull);
    owner++;
    expect(segment.submissions(1), isNull);
    segment.close();
    expect(segment.submissions(1, create: true), isNull);
  });
  test('segment boundaries are shared by playback, download and density', () {
    const ms = 360000;
    expect(DanmakuSegment.milliseconds, ms);
    expect([-1, 0, 1, ms - 1, ms, ms + 1, 2 * ms].map(DanmakuSegment.indexAt), [
      0,
      0,
      0,
      0,
      1,
      1,
      2,
    ]);
    expect([-1, 0, 1, ms - 1, ms, ms + 1, 2 * ms].map(DanmakuSegment.count), [
      0,
      0,
      1,
      1,
      1,
      2,
      2,
    ]);
  });

  test(
    'a density scan shares active reads and cannot evict the playback window',
    () async {
      final calls = <int>[];
      final recorded = <String>[];
      final gate = Completer<SegmentResult>();
      final results = <CacheAccess>[];
      final cache = DanmakuSegments(
        onLookup: results.add,
        capacity: 1,
        revision: () => 1,
        fetch: (cid, index) {
          calls.add(index);
          return index == 0 ? gate.future : Future.value(data(index));
        },
        collect: (cid, rows) => recorded.add(rows.single.idStr),
      );
      final bulk = DanmakuDensityTrend.fetchAll(
        read: (cid, i) => cache.read(cid, i, retain: false),
        cid: 8,
        durationMs: 3 * DanmakuSegment.milliseconds,
      );
      final visible = cache.read(8, 0);
      cache.collectCached(8);
      gate.complete(data(0));
      final all = await bulk;
      expect(all!.map((e) => e.idStr), unorderedEquals(['0', '1', '2']));
      expect(await cache.read(8, 0), same(await visible));
      expect(calls, [0, 1, 2]);
      expect(results.last, CacheAccess.hit);
      expect(results.where((v) => v == CacheAccess.shared), hasLength(1));
      expect(results.where((v) => v == CacheAccess.miss), hasLength(3));
      expect(recorded, unorderedEquals(['0', '1', '2']));
      cache
        ..collectCached(9)
        ..collectCached(8);
      expect(recorded.last, '0');
      expect(recorded, hasLength(4));
    },
  );
  test(
    'pending reads survive LRU pressure and fetch failures allow retries',
    () async {
      final calls = <int>[];
      final pending = Completer<SegmentResult>();
      final cache = DanmakuSegments(
        capacity: 2,
        revision: () => 1,
        collect: (_, _) {},
        fetch: (cid, i) {
          calls.add(i);
          if (i == 3) return pending.future;
          if (i == 4) throw StateError('offline');
          if (i == 5) return Future.value(const Failure(null));
          return Future.value(data(i));
        },
      );
      final first = cache.read(2, 3);
      for (final i in [0, 1, 0, 2, 0, 1, 4, 4, 5, 5]) {
        await cache.read(2, i);
      }
      expect(cache.read(2, 3), same(first));
      pending.complete(data(3));
      expect((await first).isSuccess, isTrue);
      expect(calls, [3, 0, 1, 2, 1, 4, 4, 5, 5]);
    },
  );
  test(
    'old accounts and detached decoders cannot repopulate the archive',
    () async {
      var revision = 1;
      final calls = <Completer<SegmentResult>>[];
      final entries = <String>[];
      final cache = DanmakuSegments(
        revision: () => revision,
        collect: (cid, items) => entries.add(items.single.idStr),
        fetch: (_, _) {
          calls.add(Completer<SegmentResult>());
          return calls.last.future;
        },
      );
      final old = cache.read(1, 0);
      revision++;
      final fresh = cache.read(1, 0);
      calls[0].complete(data(10));
      expect((await old as Failure).kind, FailureKind.cancelled);
      expect(cache.read(1, 0), same(fresh));
      calls[1].complete(data(11));
      await fresh;
      final closing = cache.read(1, 1);
      cache
        ..close()
        ..collectCached(1);
      calls[2].complete(data(12));
      expect((await closing as Failure).kind, FailureKind.cancelled);
      expect((await cache.read(1, 0) as Failure).kind, FailureKind.cancelled);
      expect(entries, ['11']);
      expect(calls, hasLength(3));
    },
  );
}
