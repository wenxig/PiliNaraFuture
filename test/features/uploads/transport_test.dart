import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/uploads/application/session.dart';
import 'package:pilinarafuture/features/uploads/data/creative_upload.dart';
import 'package:pilinarafuture/features/uploads/domain/submission.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/bili_client.dart';
import 'package:pilinarafuture/observability/performance.dart';

import '../../fixtures/account.dart';
import 'fixtures.dart';

final class _Server implements HttpClientAdapter {
  bool lost = false;
  bool legacy = false;
  int chunks = 3;
  int submissions = 0;
  bool closed = false;
  final requests = <RequestOptions>[];
  final payloads = <List<int>>[];
  final positions = <(String?, String?)>[];
  Object? parts;
  Object? videos;

  ResponseBody reply(Object data, {String? etag}) => ResponseBody.fromString(
    jsonEncode(data),
    200,
    headers: {
      'content-type': ['application/json'],
      if (etag != null) 'etag': [etag],
    },
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (options.path == Api.preUpload) {
      return reply({
        'OK': 1,
        'chunk_size': chunks,
        'biz_id': 105,
        'auth': 'private auth',
        if (legacy)
          'url': 'https://fixture.invalid/object'
        else ...{
          'endpoint': '%2F%2Ffirst.invalid',
          'endpoints': ['//first.invalid', '/fixture.invalid'],
          'upos_uri': 'upos://files/record.mp4',
          'put_query': 'key=server',
        },
      });
    }
    await requestStream?.drain<void>();
    if (options.path == Api.submitVideo) {
      submissions++;
      videos = jsonDecode(options.data['videos'] as String);
      if (lost) {
        throw DioException.connectionError(
          requestOptions: options,
          reason: 'private response',
        );
      }
      return reply({
        'code': 0,
        'data': {'bvid': 'BVfixture', 'aid': 555},
      });
    }
    final query = options.uri.queryParameters;
    if (query.containsKey('uploads')) {
      if (options.uri.host == 'first.invalid') {
        return reply({'message': 'private error'});
      }
      return reply({'upload_id': 'id/fixture'});
    }
    if (options.method == 'PUT') {
      payloads.add(List.from(options.data as List<int>));
      positions.add((query['start'], query['end']));
      return reply({}, etag: '"part-${payloads.length}"');
    }
    parts = jsonDecode(options.data as String);
    return reply({'OK': 1});
  }

  @override
  void close({bool force = false}) {
    closed = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Server server;
  late VideoUploads uploads;
  late AccountSelection selection;
  setUp(() {
    server = _Server();
    selection = AccountSelection()
      ..apply({.main: fixtureAccount()}, hasLogin: true);
    final client = CreativeUpload(
      createClient: () => createBiliClient()..httpClientAdapter = server,
    );
    uploads = VideoUploads(client.upload, selection);
  });
  tearDown(() async {
    await uploads.close();
    appPerformance.clear();
  });

  test('fallback endpoints use streaming PUTs and a single authenticated submission', () async {
    appPerformance.start();
    final job = uploads.start(sample());
    final samples = <double>[];
    final detach = job.progress.subscribe(samples.add);
    final result = await job.done;
    detach();
    await appPerformance.stop();
    expect(
      (result.status, result.bvid, result.aid),
      (UploadStatus.accepted, 'BVfixture', 555),
    );
    expect(server.requests.map((req) => req.method), [
      'GET',
      'POST',
      'POST',
      'PUT',
      'PUT',
      'POST',
      'POST',
    ]);
    expect(server.payloads, [
      [1, 2, 3],
      [4, 5],
    ]);
    expect(server.positions, [('0', '3'), ('3', '5')]);
    expect(server.parts, {
      'parts': [
        {'partNumber': 1, 'eTag': 'part-1'},
        {'partNumber': 2, 'eTag': 'part-2'},
      ],
    });
    expect(server.videos, [
      {'filename': 'record', 'title': 'private title', 'desc': '', 'cid': 105},
    ]);
    expect(server.requests.last.queryParameters['csrf'], 'csrf-fixture');
    for (final request in server.requests) {
      final member =
          request.path == Api.preUpload || request.path == Api.submitVideo;
      expect(request.headers.containsKey('Cookie'), member);
      expect(request.headers.containsKey('X-Upos-Auth'), !member);
      if (request.method == 'PUT') {
        expect(request.uri.queryParameters['key'], 'server');
        expect(request.uri.queryParameters['uploadId'], 'id/fixture');
      }
    }
    expect(server.closed, isTrue);
    expect(samples, orderedEquals(samples.toList()..sort()));
    expect(samples.last, 1);
    expect(job.acceptsProgress, isFalse);
    final report = appPerformance.report!;
    expect(
      report.spans.map((s) => s.operation),
      containsAll([Operation.videoUpload, Operation.videoSubmission]),
    );
    expect(jsonEncode(report), isNot(contains('private')));
    expect(jsonEncode(report), isNot(contains('fixture')));
  });

  test(
    'a legacy single endpoint without a query needs no alternative route',
    () async {
      server.legacy = true;
      final result = await uploads.start(sample()).done;
      expect(result.ok, isTrue);
      expect(server.requests[1].uri.queryParameters, contains('uploads'));
      expect(server.requests[2].uri.queryParameters['partNumber'], '1');
      expect(server.submissions, 1);
    },
  );

  test('an unconfirmed submission never automatically retries or exposes transport errors', () async {
    server.lost = true;
    final result = await uploads.start(sample()).done;
    expect(result.status, UploadStatus.uncertain);
    expect(result.message, isNot(contains('private')));
    expect(server.submissions, 1);
    expect(server.closed, isTrue);
  });

  test(
    'invalid chunk size never opens the file or initiates a transfer',
    () async {
      server.chunks = 0;
      var opened = false;
      final result = await uploads
          .start(
            sample(
              open: () {
                opened = true;
                return const Stream.empty();
              },
            ),
          )
          .done;
      expect(
        (result.status, opened, server.requests.length),
        (UploadStatus.failed, false, 1),
      );
    },
  );

  test('a changed file never reaches part assembly or submission', () async {
    final result = await uploads.start(sample(size: 6)).done;
    expect(result.status, UploadStatus.failed);
    expect(server.requests.last.method, 'PUT');
    expect(server.parts, isNull);
    expect(server.submissions, 0);
  });

  test(
    'changing accounts interrupts a blocked file stream and drains the job',
    () async {
      final started = Completer<void>();
      final input = StreamController<Uint8List>(onListen: started.complete);
      addTearDown(input.close);
      final job = uploads.start(sample(open: () => input.stream));
      await Future.any([
        started.future,
        job.done.then((value) {
          if (!started.isCompleted) {
            fail('Did not open the file: ${value.message}');
          }
        }),
      ]);
      selection.apply({.main: fixtureAccount(30)}, hasLogin: true);
      final result = await job.done;
      expect(result.status, UploadStatus.cancelled);
      expect(input.hasListener, isFalse);
      expect(uploads.jobs.peek(), isEmpty);
      expect(server.submissions, 0);
      expect(server.closed, isTrue);
    },
  );
}
