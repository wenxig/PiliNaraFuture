import 'dart:async';
import 'dart:io';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';

/// Real SQLite file, synthetic segment. Verify IDs and task metadata after
/// each read and write. Event delay includes the cost of sending input.
Future<(T, int, int)> _time<T>(FutureOr<T> Function() task) async {
  final watch = Stopwatch()..start();
  final later = Future<int>.delayed(
    Duration.zero,
    () => watch.elapsedMicroseconds,
  );
  final value = await task();
  final total = watch.elapsedMicroseconds;
  return (value, total, await later);
}

void main() {
  test('compare native archive event-loop latency and end-to-end time', () async {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final store = DanmakuArchive('${temp.path}/bench.sqlite');
    addTearDown(store.db.close);
    var cid = 0;
    for (final size in [1000, 3000, 6000]) {
      final source = [
        for (var i = 1; i <= size; i++)
          DanmakuElem(
            id: Int64(i),
            idStr: i.toString(),
            midHash: 'sender$i',
            progress: i * 10,
            mode: 1,
            content: '同一句弹幕仍然保留全部独立消息',
            fontsize: 25,
            color: 0xffffff,
            ctime: Int64(1609459200),
            weight: 5,
            attr: 4,
          ),
      ];
      final bytes = DmSegMobileReply(elems: source).writeToBuffer();
      final ids = source.map(danmakuId).toSet();
      for (var trial = 0; trial < 8; trial++) {
        for (final async in trial.isEven ? [false, true] : [true, false]) {
          cid++;
          const day = '2026-12-10';
          store.enqueue(cid, 'title', 'part', day);
          final (count, write, writeLoop) = await _time<int>(
            () => async
                ? store.saveSnapshot(cid, bytes, day: day)
                : store.ingest(cid, decodeSnapshot(bytes), day: day),
          );
          expect(count, size);
          expect(
            store.db.select('SELECT visited FROM tasks WHERE cid=?', [
              cid,
            ]).single['visited'],
            day,
          );
          final (items, read, readLoop) = await _time<List<DanmakuElem>>(
            () => async
                ? store.readWindow(cid, 0, 90000)
                : store.window(cid, 0, 90000),
          );
          expect(items.map(danmakuId).toSet(), ids);
          final (segmentCount, segment, segmentLoop) = await _time<int>(
            () => async
                ? store.saveSegment(cid, source)
                : store.ingest(cid, source),
          );
          expect(segmentCount, 0);
          // ignore: avoid_print
          print(
            'ARCHIVE $size $trial $async $write $writeLoop $read $readLoop $segment $segmentLoop',
          );
          store.db.execute('DELETE FROM tasks WHERE cid=?', [cid]);
        }
      }
    }
  });
  test('archive removal with a special pack', () async {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final store = DanmakuArchive('${temp.path}/removal.sqlite');
    addTearDown(store.db.close);
    var cid = 0;
    for (final size in [500, 1500, 3000]) {
      final source = [
        for (var i = 1; i <= size; i++)
          DanmakuElem(
            id: Int64(i),
            idStr: i.toString(),
            content: '弹幕',
            progress: i * 10,
          ),
      ];
      for (var trial = 0; trial < 6; trial++) {
        for (final async in trial.isEven ? [false, true] : [true, false]) {
          cid++;
          store.enqueue(cid, 'title', 'part', '2026-12-10');
          store.db.execute("INSERT INTO packs(cid,url) VALUES(?,'pack')", [
            cid,
          ]);
          expect(store.ingest(cid, source, pack: 'pack'), size);
          final (_, total, event) = await _time<void>(() {
            if (async) return store.remove(cid);
            store.db.execute('DELETE FROM tasks WHERE cid=?', [cid]);
          });
          for (final table in [
            'tasks',
            'items',
            'pack_items',
            'packs',
            'long_cues',
          ]) {
            expect(store.db.select('SELECT 1 FROM $table LIMIT 1'), isEmpty);
          }
          // ignore: avoid_print
          print('REMOVE $size $trial $async $total $event');
        }
      }
    }
  });
}
