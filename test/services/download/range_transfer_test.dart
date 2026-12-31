import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/features/downloads/data/range_transfer.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/services/download/download_manager.dart';

ResponseBody reply(int status, String data, {String? range, int? length}) =>
    ResponseBody.fromString(
      data,
      status,
      headers: {
        if (range != null) 'content-range': [range],
        if (length != null) 'content-length': ['$length'],
      },
    );

final class _MediaAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? data,
    Future<void>? cancelFuture,
  ) async {
    expect(options.headers['range'], 'bytes=3-');
    expect(options.headers['accept-encoding'], 'identity');
    if (options.path.contains('failed')) {
      throw const SocketException('private URL');
    }
    return reply(206, 'def', range: 'bytes 3-5/6', length: 3);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late File target;
  late CancelToken cancel;
  late List<(int, int)> progress;
  late List<int> offsets;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('media-range');
    target = File('${directory.path}/private-file');
    await target.writeAsString('abc');
    cancel = CancelToken();
    progress = [];
    offsets = [];
  });

  tearDown(() async {
    appPerformance.clear();
    await directory.delete(recursive: true);
  });

  Future<void> run(List<ResponseBody> replies) => RangeTransfer(
    target: target,
    read: (offset, _) async {
      offsets.add(offset);
      return replies.removeAt(0);
    },
    cancellation: cancel,
    onProgress: (done, total) => progress.add((done, total)),
  ).run();

  test(
    'CDN splits one open-ended request into several partial responses',
    () async {
      await run([
        reply(206, 'de', range: 'bytes 3-4/7', length: 2),
        reply(206, 'fg', range: 'bytes 5-6/7'),
      ]);
      expect(offsets, [3, 5]);
      expect(progress.last, (7, 7));
      expect(await target.readAsString(), 'abcdefg');
    },
  );

  test('an unknown total requires proof of end of file', () async {
    await run([
      reply(206, 'de', range: 'bytes 3-4/*'),
      reply(416, 'not media', range: 'bytes */5'),
    ]);
    expect(offsets, [3, 5]);
    expect(progress.last, (5, 5));
    expect(await target.readAsString(), 'abcde');
  });

  test('an ignored Range replaces the old file only after success', () async {
    await run([reply(200, 'abcdef', length: 6)]);
    expect(await target.readAsString(), 'abcdef');
    expect(directory.listSync(), hasLength(1));
  });

  test('failure while replacing never truncates the original file', () async {
    await expectLater(
      run([reply(200, 'de', length: 6)]),
      throwsFormatException,
    );
    expect(await target.readAsString(), 'abc');
    expect(directory.listSync(), hasLength(1));
  });

  test(
    'short partial response remains resumable but never signals completion',
    () async {
      await expectLater(
        run([reply(206, 'de', range: 'bytes 3-5/6')]),
        throwsFormatException,
      );
      expect(await target.readAsString(), 'abcde');
      expect(progress, isNot(contains((6, 6))));
      await run([reply(206, 'f', range: 'bytes 5-5/6')]);
      expect(await target.readAsString(), 'abcdef');
    },
  );

  test('changed total cannot corrupt previously accepted ranges', () async {
    await expectLater(
      run([
        reply(206, 'de', range: 'bytes 3-4/8'),
        reply(206, 'fg', range: 'bytes 5-6/7'),
      ]),
      throwsFormatException,
    );
    expect(await target.readAsString(), 'abcde');
  });

  test(
    'reject malformed, displaced and unsatisfied responses before appending',
    () async {
      for (final body in [
        reply(416, 'bad'),
        reply(416, 'bad', range: 'bytes */5'),
        reply(206, 'def'),
        reply(206, 'def', range: 'bytes 0-2/6'),
        reply(206, 'def', range: 'bytes 3-5/6', length: 2),
        reply(206, 'defg', range: 'bytes 3-5/6'),
        reply(200, '', length: 0),
        reply(200, 'unexpected', length: -1),
        reply(200, 'compressed')..headers['content-encoding'] = ['gzip'],
        reply(503, 'text'),
      ]) {
        await expectLater(run([body]), throwsFormatException);
        expect(await target.readAsString(), 'abc');
      }
      expect(progress, isEmpty);
    },
  );

  test('cancellation before an initial request creates no new file', () async {
    await target.delete();
    cancel.cancel();
    await expectLater(run([]), throwsA(isA<DioException>()));
    expect(offsets, isEmpty);
    expect(target.existsSync(), isFalse);
  });

  test('interrupted full stream leaves only the original file', () async {
    Stream<Uint8List> bytes() async* {
      yield utf8.encode('abc');
      cancel.cancel();
      yield utf8.encode('def');
    }

    await expectLater(
      run([ResponseBody(bytes(), 200)]),
      throwsA(isA<DioException>()),
    );
    expect(directory.listSync(), hasLength(1));
    expect(await target.readAsString(), 'abc');
  });

  for (final fail in [true, false]) {
    test(
      'manager notifies once and records only a typed outcome for failure=$fail',
      () async {
        final client = Dio()..httpClientAdapter = _MediaAdapter();
        addTearDown(client.close);
        final results = <Object?>[];
        appPerformance.start();
        final manager = DownloadManager(
          client: client,
          path: target.path,
          url: 'https://private-file.test/${fail ? "failed" : "ok"}',
          onReceiveProgress: null,
          onDone: ([issue]) => results.add(issue),
        );
        await manager.task;
        await appPerformance.stop();
        expect(results, hasLength(1));
        expect(results.single == null, !fail);
        expect(
          manager.status,
          fail ? DownloadStatus.failDownload : DownloadStatus.completed,
        );
        expect(await target.readAsString(), fail ? 'abc' : 'abcdef');
        final report = appPerformance.report!;
        final op = report.spans.singleWhere(
          (s) => s.operation == Operation.downloadTransfer,
        );
        expect(op.outcome, fail ? Outcome.failed : Outcome.success);
        expect(jsonEncode(report.toJson()), isNot(contains('private-file')));
      },
    );
  }
}
