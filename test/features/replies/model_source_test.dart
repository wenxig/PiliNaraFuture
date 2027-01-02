import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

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
  final image = bundledCatalog[ReviewStage.image]!;
  final locations = modelLocations(image, image.sidecar!);
  Response<ResponseBody> body(Uri url) => Response<ResponseBody>(
    requestOptions: RequestOptions(path: url.toString()),
    data: ResponseBody.fromBytes([3, 4], 200),
    statusCode: 200,
  );
  DioException offline() => DioException(
    requestOptions: RequestOptions(),
    type: DioExceptionType.connectionError,
  );

  DioException rejected(int status, Map<String, String> headers) {
    final request = RequestOptions(path: locations.first.uri.toString());
    return DioException(
      requestOptions: request,
      response: Response<void>(
        requestOptions: request,
        statusCode: status,
        headers: Headers.fromMap({
          for (final e in headers.entries) e.key: [e.value],
        }),
      ),
      type: DioExceptionType.badResponse,
    );
  }

  test(
    'explicit quotas respect the response clock and do not try a mirror',
    () async {
      const start = 1735689600;
      final failure = rejected(403, {
        'date': 'Wed, 01 Jan 2025 00:00:00 GMT',
        'X-RateLimit-Remaining': '0',
        'x-ratelimit-reset': '${start + 312}',
        'retry-after': '40',
      });
      final calls = <ModelLocation>[];
      await expectLater(
        requestModelBody(locations, cancel, (location) {
          calls.add(location);
          throw failure;
        }),
        throwsA(
          isA<ModelRateLimit>()
              .having((e) => e.host, 'host', 'api.github.com')
              .having((e) => e.delay, 'delay', const Duration(seconds: 312)),
        ),
      );
      expect(calls, [locations.first]);
      expect(
        ModelRateLimit.from(rejected(403, {'retry-after': '75'}))?.delay,
        const Duration(seconds: 75),
      );
      expect(
        ModelRateLimit.from(rejected(429, {'x-ratelimit-reset': 'abc'}))?.delay,
        const Duration(minutes: 1),
      );
      expect(ModelRateLimit.from(rejected(403, {})), isNull);
      expect(ModelRateLimit.from(rejected(404, {'retry-after': '9'})), isNull);
      expect(ModelRateLimit.from(offline()), isNull);
    },
  );

  test('only the pinned legacy classifier can use the repository fallback', () {
    final head = image.sidecar!;
    for (final blob in [
      ModelBlob(head.asset, head.size + 1, head.sha256),
      ModelBlob(ModelAsset.imageHead, head.size, head.sha256),
      ModelBlob(head.asset, head.size, '0' * 64),
      image.graph,
    ]) {
      final source = modelLocations(image, blob).single;
      expect(source.uri.host, 'github.com');
      expect(source.accept, isNull);
    }
  });

  test(
    'one raw fallback for the same classifier after a request failure',
    () async {
      final calls = <ModelLocation>[];
      final result = await requestModelBody(locations, cancel, (
        location,
      ) async {
        calls.add(location);
        if (calls.length == 1) throw offline();
        return body(location.uri);
      });
      expect(calls, locations);
      expect(result.realUri, locations.last.uri);
      calls.clear();
      await requestModelBody(locations, cancel, (location) async {
        calls.add(location);
        return body(location.uri);
      });
      expect(calls, [locations.first]);
    },
  );

  test('cancellation and insecure responses cannot fall through to a second request', () async {
    var attempts = 0;
    await expectLater(
      requestModelBody(locations, cancel, (source) async {
        attempts++;
        return body(source.uri.replace(scheme: 'http'));
      }),
      throwsFormatException,
    );
    expect(attempts, 1);
    await expectLater(
      requestModelBody(locations, cancel, (source) {
        attempts++;
        cancel.cancel();
        throw offline();
      }),
      throwsA(isA<DioException>()),
    );
    expect(attempts, 2);
    await expectLater(
      requestModelBody(locations, cancel, (source) async {
        attempts++;
        return body(source.uri);
      }),
      throwsA(isA<DioException>()),
    );
    expect(attempts, 2);
  });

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
