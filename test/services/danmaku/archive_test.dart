import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

import 'package:pilinarafuture/features/danmaku/data/archive_client.dart';
import 'package:pilinarafuture/features/danmaku/domain/archive_request.dart';
import 'package:pilinarafuture/features/danmaku/rendering/scene.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart'
    hide Response;
import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';
import 'package:pilinarafuture/services/danmaku/download_queue.dart';

void main() {
  test('删除含多个弹幕包的任务会等待事务并保留同 ID 的其他分 P', () async {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final store = DanmakuArchive('${temp.path}/packs.sqlite');
    final queue = DanmakuDownloadQueue(
      store,
      isLoggedIn: () => true,
      fetch: (_) => fail('no fetch'),
    );
    for (final cid in [1, 2]) {
      store.enqueue(cid, 'title', 'part', queue.today);
      for (final url in ['a', 'b']) {
        store.db.execute('INSERT INTO packs(cid,url) VALUES(?,?)', [cid, url]);
        store.ingest(cid, [
          DanmakuElem(idStr: 's', mode: 7, content: '[0,0,1,65,"text"]'),
        ], pack: url);
      }
    }
    await Future.wait([queue.remove(1), queue.close()]);
    final check = DanmakuArchive(store.path);
    addTearDown(check.db.close);
    for (final table in [
      'tasks',
      'items',
      'pack_items',
      'packs',
      'long_cues',
    ]) {
      final rows = check.db.select('SELECT cid FROM $table');
      expect(rows, hasLength(table.contains('pack') ? 2 : 1));
      expect(rows.every((row) => row['cid'] == 2), true);
    }
    expect(check.db.select('PRAGMA foreign_key_check'), isEmpty);
  });

  test('归档删除异常会回滚包关系和原始弹幕', () async {
    final store = DanmakuArchive(':memory:');
    addTearDown(store.db.close);
    store
      ..enqueue(7, 'a', 'b', '2026-03-01')
      ..ingest(7, [DanmakuElem(idStr: 'd')], pack: 'p')
      ..db.execute(
        "CREATE TRIGGER test_stop BEFORE DELETE ON tasks BEGIN SELECT RAISE(ABORT,'stop'); END",
      );
    await expectLater(store.remove(7), throwsA(anything));
    expect(store.db.select('SELECT id FROM pack_items').single['id'], 'd');
    expect(store.window(7, 0, 1).single.idStr, 'd');
    store.db.execute('DROP TRIGGER test_stop');
    await store.remove(7);
    expect(store.window(7, 0, 1), isEmpty);
  });
  test('退出会唤醒限流等待并保留服务端要求的恢复时间', () async {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final store = DanmakuArchive('${temp.path}/sleep.sqlite');
    final queue = DanmakuDownloadQueue(
      store,
      isLoggedIn: () => true,
      fetch: (_) => fail('限流中不应发起请求'),
    );
    final until = DateTime.now()
        .add(const Duration(minutes: 5))
        .millisecondsSinceEpoch;
    store
      ..enqueue(1, '标题', 'P1', queue.today)
      ..db.execute('UPDATE scheduler SET until_ms=?', [until]);
    final worker = queue.start();
    final close = queue.close();
    expect(queue.close(), same(close));
    await Future.wait([worker, close]).timeout(const Duration(seconds: 2));
    final opened = DanmakuArchive(store.path);
    addTearDown(opened.db.close);
    expect(
      opened.db.select('SELECT until_ms FROM scheduler').single['until_ms'],
      until,
    );
    expect(
      opened.db.select('SELECT state FROM tasks').single['state'],
      'queued',
    );
  });

  for (final failed in [false, true]) {
    test('退出时取消请求，迟到的${failed ? '异常' : '清单'}不改变游标或重试次数', () async {
      final temp = Directory.systemTemp.createTempSync();
      addTearDown(() => temp.deleteSync(recursive: true));
      final store = DanmakuArchive('${temp.path}/active.sqlite');
      final pending = Completer<List<int>>();
      var stops = 0;
      final queue = DanmakuDownloadQueue(
        store,
        isLoggedIn: () => true,
        fetch: (request) {
          expect(request, isA<ArchiveManifest>());
          return pending.future;
        },
        cancel: () {
          stops++;
          if (failed) {
            pending.completeError(const ArchiveFailure(500, 'failed'));
          } else {
            pending.complete(DmWebViewReply().writeToBuffer());
          }
        },
      );
      store.enqueue(1, '标题', 'P1', queue.today);
      final before = Map.of(queue.entries.single);
      final worker = queue.start();
      expect(queue.activeCid, 1);
      await Future.wait([queue.close(), worker, queue.close()]);
      expect(stops, 1);
      queue.resumeAfterLogin();
      await queue.start();
      final opened = DanmakuArchive(store.path);
      addTearDown(opened.db.close);
      expect(opened.db.select('SELECT * FROM tasks').single, before);
    });
  }

  test('全弹幕按 2/3 绘制字号 18，禁用时与字号 25 一致', () async {
    Future<List<int>> pixels(int size, DanmakuOption options) async {
      final scene = FullDanmakuScene(options)
        ..replace([
          DanmakuElem(id: Int64.ONE, mode: 5, content: 'ABC', fontsize: size),
        ]);
      final recorder = PictureRecorder();
      scene.paint(Canvas(recorder), const Size(200, 48), 0);
      final picture = recorder.endRecording();
      final image = await picture.toImage(200, 48);
      final data = await image.toByteData();
      image.dispose();
      picture.dispose();
      scene.dispose();
      return data!.buffer.asUint8List();
    }

    const option = DanmakuOption(fontSize: 30);
    final large = await pixels(25, option);
    final small = await pixels(18, option);
    expect(small, isNot(equals(large)));
    expect(small, await pixels(25, option.copyWith(fontSize: 20)));
    expect(await pixels(18, option.copyWith(smallFontScale: 1)), large);
  });

  test('异步写入保持原子性，长弹幕跨窗可见，关库前完成待写数据', () async {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final store = DanmakuArchive('${temp.path}/writer.sqlite');
    final queue = DanmakuDownloadQueue(
      store,
      isLoggedIn: () => false,
      fetch: (_) => fail('unexpected fetch'),
    );
    store.enqueue(7, 'test', 'P1', queue.today);
    final cues = [
      for (var id = 1; id <= 1000; id++)
        DanmakuElem(idStr: '$id', progress: id, content: 'same'),
      DanmakuElem(
        idStr: 'long',
        progress: 500,
        mode: 7,
        content: '[0,0,1,65,"text"]',
      ),
    ];
    final first = queue.collectSegment(7, cues);
    final second = queue.collectSegment(7, cues);
    await Future.wait([first, second]);
    final result = await store.readWindow(7, 30000, 31000);
    expect(result.single.idStr, 'long');
    expect(queue.entries.single['count'], 1001);
    expect(await store.readWindow(8, 0, 10000), isEmpty);
    await expectLater(
      store.saveSegment(7, [DanmakuElem(idStr: 'rollback'), DanmakuElem()]),
      throwsFormatException,
    );
    final last = queue.collectSegment(7, [DanmakuElem(idStr: 'last')]);
    await Future.wait([last, queue.close()]);
    final check = DanmakuArchive(store.path);
    addTearDown(check.db.close);
    expect(
      check.window(7, 0, 10000).map(danmakuId),
      unorderedEquals([...cues.map(danmakuId), 'last']),
    );
  });

  test('普通分段与任务移除共用同一写队列，不会复活已删除的任务', () async {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final store = DanmakuArchive('${temp.path}/remove.sqlite');
    final queue = DanmakuDownloadQueue(
      store,
      isLoggedIn: () => false,
      fetch: (_) => fail('unexpected fetch'),
    );
    addTearDown(queue.close);
    store.enqueue(42, 'test', 'P1', queue.today);
    final items = [
      for (var id = 1; id <= 1000; id++)
        DanmakuElem(idStr: '$id', content: 'same'),
    ];
    await Future.wait([
      queue.collectSegment(42, items),
      queue.remove(42),
      queue.collectSegment(42, items),
    ]);
    expect(queue.entries, isEmpty);
    expect(store.window(42, 0, 1), isEmpty);
  });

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
    archive
      ..enqueue(42, '标题', 'P1', '2026-12-10')
      ..enqueue(43, '标题', 'P2', '2026-12-10')
      ..ingest(42, burst, day: '2026-12-10')
      ..db.close();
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
    archive
      ..ingest(42, [], day: '2021-01-01')
      ..update(42, '2026-12-12');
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
      fetch: (request) async {
        attempts++;
        if (attempts == 1) {
          throw const ArchiveFailure(429, '限流', Duration(seconds: 90));
        }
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
    queue.change(10, .paused);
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

  test('断网三次后保留游标，重新打开数据库、登录后从原日期继续', () async {
    final temp = Directory.systemTemp.createTempSync();
    final path = '${temp.path}/archive.sqlite';
    var store = DanmakuArchive(path);
    addTearDown(() {
      store.db.close();
      temp.deleteSync(recursive: true);
    });
    var time = DateTime.utc(2026, 12, 9, 20);
    final calls = <String>[];
    final ctime = Int64(
      DateTime.utc(2014, 2, 1).millisecondsSinceEpoch ~/ 1000,
    );
    final sparse = DanmakuElem(idStr: 'shared', ctime: ctime, content: '第一分 P');
    final burst = [
      for (var i = 0; i < 1000; i++)
        DanmakuElem(
          idStr: i == 0 ? 'shared' : 'hot$i',
          ctime: Int64(time.millisecondsSinceEpoch ~/ 1000),
          content: '第二分 P',
        ),
    ];
    var offline = true, expired = false;
    DanmakuDownloadQueue openQueue() => DanmakuDownloadQueue(
      store,
      isLoggedIn: () => true,
      now: () => time,
      sleep: (delay) async {
        time = time.add(delay);
      },
      fetch: (request) async {
        if (request is ArchiveManifest) return DmWebViewReply().writeToBuffer();
        final ArchiveSnapshot(:cid, :day) = request as ArchiveSnapshot;
        calls.add('$cid/$day');
        if (cid == 1 && day == '2014-02-01') {
          if (offline) throw const SocketException('offline');
          if (expired) throw const ArchiveFailure(-101, '等待登录');
          return DmSegMobileReply(elems: [sparse]).writeToBuffer();
        }
        return DmSegMobileReply(
          elems: day == '2026-12-10' ? (cid == 1 ? [sparse] : burst) : [],
        ).writeToBuffer();
      },
    );
    var queue = openQueue();
    for (final cid in [1, 2]) {
      store.enqueue(cid, '视频', 'P$cid', queue.today);
    }
    await queue.start();
    expect(calls.where((s) => s == '1/2014-02-01'), hasLength(3));
    expect(queue.entries.first['state'], 'failed');
    expect(queue.entries.first['cursor'], '2014-02-01');
    expect(queue.entries.last['count'], 1000);
    expect(queue.entries.last['visited'], '2026-12-09');
    final oldUntil = queue.until;
    store.db.close();
    store = DanmakuArchive(path);
    queue = openQueue();
    expect(queue.until, oldUntil);
    offline = false;
    expired = true;
    store.db.execute("UPDATE tasks SET state='queued' WHERE cid=1");
    await queue.start();
    expect(queue.entries.first['state'], 'login');
    expect(queue.entries.first['count'], 1);
    expired = false;
    final done = Completer<void>();
    queue.addListener(() {
      if (!done.isCompleted &&
          queue.activeCid == null &&
          queue.entries.first['state'] == 'done') {
        done.complete();
      }
    });
    queue.resumeAfterLogin();
    await done.future;
    expect(calls.sublist(calls.length - 2), ['1/2014-02-01', '1/2014-01-31']);
    expect(store.window(1, 0, 1).single.content, '第一分 P');
    for (final (cid, count) in [(1, 1), (2, 1000)]) {
      final out = File('${temp.path}/$cid.xml');
      expect(await store.exportXml(cid, out.path), count);
      final rows = XmlDocument.parse(out.readAsStringSync())
          .findAllElements('d');
      expect(
        rows.map((e) => e.getAttribute('p')!.split(',').last).toSet(),
        hasLength(count),
      );
      expect(
        rows.every((r) => r.innerText == (cid == 1 ? '第一分 P' : '第二分 P')),
        isTrue,
      );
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
  test('主客户端先解压弹幕和业务错误，CDN 已自动解压', () {
    Response<dynamic> compressed(
      List<int> data,
      String encoding,
      String type,
    ) => Response(
      requestOptions: RequestOptions(),
      statusCode: 200,
      data: data,
      headers: Headers.fromMap({
        'content-type': [type],
        'content-encoding': [encoding],
      }),
    );

    const binary = 'application/octet-stream';
    final snapshot = DmSegMobileReply(
      elems: [DanmakuElem(id: Int64.ONE, content: '测试')],
    ).writeToBuffer();
    final response = compressed(gzip.encode(snapshot), 'gzip', binary);
    expect(decodeSnapshot(archivePayload(response)).single.content, '测试');
    expect(
      archivePayload(compressed(snapshot, 'gzip', binary), cdn: true),
      snapshot,
    );

    // Brotli 未压缩块，内容为 {"code":-101}。
    final error = compressed(
      [0x0b, 0x06, 0x80, ...utf8.encode('{"code":-101}'), 0x03],
      'br',
      'application/json',
    );
    expect(
      () => archivePayload(error),
      throwsA(isA<ArchiveFailure>().having((e) => e.code, 'code', -101)),
    );
  });

  test('空快照、业务错误与异常 protobuf 分开处理', () {
    Response<dynamic> response(List<int> data, int status, String type) =>
        Response(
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
