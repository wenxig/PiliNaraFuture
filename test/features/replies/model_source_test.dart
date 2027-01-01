import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/data/model_source.dart';

void main() {
  late Directory dir;
  late File part;
  late CancelToken cancel;
  final events = <int>[];
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('pili_resume');
    part = await File.fromUri(dir.uri.resolve('review.part'))
        .writeAsBytes([1, 2]);
    cancel = CancelToken();
    events.clear();
  });
  tearDown(() => dir.delete(recursive: true));
  Future<void> run(int code, List<int> data, {String? range}) =>
      transferModelBytes(
        part: part,
        size: 4,
        cancel: cancel,
        progress: events.add,
        fetch: (offset) async {
          expect(offset, 2);
          return Response<ResponseBody>(
            data: ResponseBody.fromBytes(data, code),
            statusCode: code,
            headers: Headers.fromMap({
              if (range != null) 'content-range': [range],
            }),
            requestOptions: RequestOptions(),
          );
        },
      );
  test(
    'resume appends an exact suffix and never requests a complete file',
    () async {
      await run(206, [3, 4], range: 'bytes 2-3/4');
      expect(events, [2, 4]);
      expect(await part.readAsBytes(), [1, 2, 3, 4]);
      await transferModelBytes(
        part: part,
        size: 4,
        cancel: cancel,
        progress: events.add,
        fetch: (_) => fail('unnecessary download'),
      );
      expect(events, [2, 4, 4]);
    },
  );
  test('a server ignoring Range restarts without repeating bytes', () async {
    await run(200, [5, 6, 7, 8]);
    expect(events, [2, 0, 4]);
    expect(await part.readAsBytes(), [5, 6, 7, 8]);
  });
  test(
    'unverifiable or inconsistent ranges never change the partial file',
    () async {
      for (final range in [
        null,
        '',
        'bytes 1-3/4',
        'bytes 2-2/4',
        'bytes 2-3/*',
        'bytes 2-3/7',
      ]) {
        await expectLater(
          run(206, [3, 4], range: range),
          throwsFormatException,
        );
        expect(await part.readAsBytes(), [1, 2]);
      }
      await expectLater(
        run(200, [3, 4], range: 'bytes 2-3/4'),
        throwsFormatException,
      );
      await expectLater(
        run(206, [3, 4, 5], range: 'bytes 2-3/4'),
        throwsFormatException,
      );
      expect(await part.readAsBytes(), [1, 2]);
    },
  );
  test('a short response preserves transferred bytes for retry', () async {
    await expectLater(
      run(206, [3], range: 'bytes 2-3/4'),
      throwsA(isA<HttpException>()),
    );
    expect(await part.readAsBytes(), [1, 2, 3]);
  });
  test('a cancelled resume never performs network IO', () async {
    cancel.cancel();
    await expectLater(
      transferModelBytes(
        part: part,
        size: 4,
        cancel: cancel,
        progress: events.add,
        fetch: (_) => fail('unexpected network request'),
      ),
      throwsA(isA<DioException>()),
    );
    expect(await part.readAsBytes(), [1, 2]);
  });
}
