import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart'
    hide Response;
import 'package:pilinarafuture/pages/danmaku/full_canvas.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';
import 'package:pilinarafuture/services/danmaku/download_queue.dart';
import 'package:xml/xml.dart';

void main() {
  test('跨来源同毫秒 100 条在归档、绘制、回看和 XML 中逐 ID 一致', () async {
    final temp = Directory.systemTemp.createTempSync();
    final path = '${temp.path}/archive.sqlite';
    var archive = DanmakuArchive(path);
    addTearDown(() {
      archive.db.close();
      temp.deleteSync(recursive: true);
    });
    final burst = [
      for (var i = 0; i < 100; i++)
        DanmakuElem(
          id: Int64(i + 1),
          progress: 1234,
          mode: 1 + i % 6,
          content: '同文 <&>',
          fontsize: 25,
          color: 0x123456,
          midHash: 'abcdef',
          ctime: Int64(1609459200),
        ),
    ];
    final ids = burst.map(danmakuId).toSet();
    archive.enqueue(42, '标题', 'P1', '2026-12-10');
    archive.enqueue(43, '标题', 'P2', '2026-12-10');
    archive.ingest(42, burst, day: '2026-12-10');
    archive.db.close();
    archive = DanmakuArchive(path);
    expect(
      archive.db
          .select('SELECT cursor FROM tasks WHERE cid=42')
          .first['cursor'],
      '2021-01-01',
    );
    archive.ingest(42, [burst.first], pack: 'test');
    final records = archive.window(42, 0, 2000);
    expect(records.map(danmakuId).toSet(), ids);
    expect(archive.window(43, 0, 2000), isEmpty);
    final scene = FullDanmakuScene(const DanmakuOption())
      ..replace([...records, burst.first]);
    addTearDown(scene.dispose);
    for (final ms in [1233, 1234, 12000, 1234]) {
      final rec = PictureRecorder();
      final drawn = <String>[];
      scene.paint(Canvas(rec), const Size(480, 360), ms, onDraw: drawn.add);
      rec.endRecording().dispose();
      expect(drawn, unorderedEquals(ms == 1234 ? ids : <String>{}));
    }
    final xml = File('${temp.path}/42.xml');
    expect(await archive.exportXml(42, xml.path), 100);
    final rows = XmlDocument.parse(xml.readAsStringSync()).findAllElements('d');
    expect(
      rows.map((e) => e.getAttribute('p')!.split(',').last),
      unorderedEquals(ids),
    );
    for (final e in rows) {
      final fields = e.getAttribute('p')!.split(',');
      expect(fields.first, '1.234');
      expect(fields.sublist(2, 7), [
        '25',
        '1193046',
        '1609459200',
        '0',
        'abcdef',
      ]);
      expect(e.innerText, '同文 <&>');
    }
    expect(
      () => archive.ingest(42, [
        DanmakuElem(idStr: 'new'),
        DanmakuElem(),
      ], day: '2021-01-01'),
      throwsFormatException,
    );
    expect(archive.window(42, 0, 2000), hasLength(100));
    archive.ingest(42, [], day: '2021-01-01');
    archive.update(42, '2026-12-12');
    expect(
      archive.db.select('SELECT floor FROM tasks WHERE cid=42').first['floor'],
      '2026-12-09',
    );
  });

  test('图集批绘同屏一千个独立 ID 并支持拖动回看', () {
    final items = [
      for (var i = 0; i < 1000; i++)
        DanmakuElem(
          idStr: '$i',
          content: '同文',
          progress: 1000,
          mode: 1 + i % 6,
          fontsize: 25,
        ),
    ];
    final scene = FullDanmakuScene(const DanmakuOption(), atlasScale: 2)
      ..replace([...items, items.first]);
    addTearDown(scene.dispose);
    for (final ms in [1500, 20000, 1500]) {
      final recorder = PictureRecorder();
      final drawn = <String>[];
      scene.paint(
        Canvas(recorder),
        const Size(640, 360),
        ms,
        onDraw: drawn.add,
      );
      recorder.endRecording().dispose();
      expect(
        drawn,
        unorderedEquals(ms == 1500 ? items.map(danmakuId) : const <String>[]),
      );
    }
    expect(scene.atlasBytes, greaterThan(0));
  });

  test('两个 CID 共享退避，暂停中的旧响应不推进游标，重启后继续', () async {
    final temp = Directory.systemTemp.createTempSync();
    final archive = DanmakuArchive('${temp.path}/test.sqlite');
    addTearDown(() {
      archive.db.close();
      temp.deleteSync(recursive: true);
    });
    final date = DateTime.utc(2026, 12, 10);
    var time = date, attempts = 0;
    final sleeps = <Duration>[];
    final pending = Completer<List<int>>();
    final inFlight = Completer<void>();
    final queue = DanmakuDownloadQueue(
      archive,
      isLoggedIn: () => true,
      now: () => time,
      sleep: (delay) async {
        sleeps.add(delay);
        time = time.add(delay);
      },
      fetch: (path, {query, cdn = false}) async {
        attempts++;
        if (attempts == 1)
          throw const ArchiveFailure(429, '限流', Duration(seconds: 90));
        if (attempts == 2) {
          inFlight.complete();
          return pending.future;
        }
        return [];
      },
    );
    for (final cid in [10, 11]) {
      archive.enqueue(cid, '标题', 'P$cid', queue.today);
    }
    archive.db.execute('UPDATE tasks SET manifest=1');
    final run = queue.start();
    await inFlight.future;
    expect(time.difference(date).inSeconds, 90);
    queue.change(10, 'paused');
    pending.complete([]);
    await run;
    expect(queue.entries.first['state'], 'paused');
    expect(queue.entries.first['visited'], null);
    expect(queue.entries.last['state'], 'done');
    final saved = queue.until;
    final reopened = DanmakuArchive(archive.path);
    try {
      expect(
        reopened.db.select('SELECT until_ms FROM scheduler').first['until_ms'],
        saved,
      );
      expect(saved, greaterThan(time.millisecondsSinceEpoch));
    } finally {
      reopened.db.close();
    }
  });

  test('保护弹幕、无效时间与同日满池均回退一天', () {
    for (final e in [
      DanmakuElem(attr: 1, ctime: Int64(1500000000)),
      DanmakuElem(),
      DanmakuElem(ctime: Int64(1609459200)),
    ]) {
      expect(nextHistoryDay('2021-01-01', [e]), '2020-12-31');
    }
  });
  test('空快照、业务错误与异常 protobuf 分开处理', () {
    Response response(List<int> data, int status, String type) => Response(
      requestOptions: RequestOptions(),
      statusCode: status,
      data: data,
      headers: Headers.fromMap({
        'content-type': [type],
        'retry-after': ['90'],
      }),
    );
    expect(
      decodeSnapshot(
        archivePayload(response([], 200, 'application/octet-stream')),
      ),
      isEmpty,
    );
    expect(
      () => archivePayload(
        response('{"code":-101}'.codeUnits, 200, 'application/json'),
      ),
      throwsA(isA<ArchiveFailure>().having((e) => e.code, 'code', -101)),
    );
    expect(
      () => archivePayload(response([], 429, 'text/html')),
      throwsA(
        isA<ArchiveFailure>().having(
          (e) => e.retryAfter,
          'delay',
          const Duration(seconds: 90),
        ),
      ),
    );
    expect(() => decodeSnapshot([0x78, 0x01]), throwsFormatException);
    expect(
      () => archivePayload(response([], 200, 'text/html')),
      throwsFormatException,
    );
  });
}
