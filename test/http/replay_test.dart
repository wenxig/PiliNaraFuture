import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/http/retry_interceptor.dart';
import 'package:pilinarafuture/http/transport/replay.dart';

final class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final ResponseBody Function(RequestOptions) reply;
  final requests = <RequestOptions>[];
  final first = Completer<void>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (!first.isCompleted) first.complete();
    return reply(options);
  }

  @override
  void close({bool force = false}) {}
}

Dio _client(_Adapter adapter, {int retries = 1, int delay = 1}) {
  final dio = Dio()..httpClientAdapter = adapter;
  dio.interceptors.add(RetryInterceptor(dio, retries, delay));
  addTearDown(dio.close);
  return dio;
}

DioException _disconnected(RequestOptions request) => DioException(
  requestOptions: request,
  type: DioExceptionType.connectionError,
);

ResponseBody _redirect(int status, String location) => ResponseBody.fromString(
  '',
  status,
  headers: {
    'location': [location],
  },
);

void main() {
  const policy = ReplayPolicy(3, 10);
  const target = 'https://api.example.test/start';

  test(
    'only reads without a body can be replayed and the backoff is bounded',
    () {
      final original = RequestOptions(path: target, extra: const {'scope': 7});
      var current = original;
      for (final ms in [10, 20, 30]) {
        final result = policy.retry(_disconnected(current))!;
        expect(result.delay, Duration(milliseconds: ms));
        expect(result.next.extra['scope'], 7);
        expect(result.next, isNot(same(current)));
        current = result.next;
      }
      expect(policy.retry(_disconnected(current)), isNull);
      expect(original.extra, {'scope': 7});
      for (final options in [
        original.copyWith(method: 'POST'),
        original.copyWith(method: 'DELETE'),
        original.copyWith(method: 'PATCH'),
        original.copyWith(method: 'PUT'),
        original.copyWith(data: {'body': 1}),
        original.copyWith(responseType: ResponseType.stream),
        original.copyWith(extra: {RetryInterceptor.skipTransportRetry: true}),
      ]) {
        expect(policy.retry(_disconnected(options)), isNull);
      }
      expect(
        policy.retry(_disconnected(original.copyWith(method: 'HEAD'))),
        isNotNull,
      );
    },
  );

  test('a cancelled backoff never opens another transport', () async {
    final adapter = _Adapter((r) => throw _disconnected(r));
    final client = _client(adapter, delay: 50);
    final token = CancelToken();
    final pending = expectLater(
      client.get(target, cancelToken: token),
      throwsA(
        isA<DioException>().having(
          (e) => e.type,
          'type',
          DioExceptionType.cancel,
        ),
      ),
    );
    await adapter.first.future;
    await Future<void>.delayed(Duration.zero);
    token.cancel();
    await pending;
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(adapter.requests, hasLength(1));
  });

  test('a transport failure cannot duplicate a write', () async {
    final adapter = _Adapter((r) => throw _disconnected(r));
    final client = _client(adapter);
    await expectLater(
      client.post(target, data: {'value': 1}),
      throwsA(isA<DioException>()),
    );
    expect(adapter.requests, hasLength(1));
  });

  test(
    'relative redirect chain replaces query and sheds cross-origin credentials',
    () async {
      final adapter = _Adapter(
        (request) => switch (request.uri.path) {
          '/start' => _redirect(302, '/next?page=3'),
          '/next' => _redirect(307, 'https://cdn.example.test/final'),
          _ => ResponseBody.fromString('done', 200),
        },
      );
      final result = await _client(adapter).get<String>(
        target,
        queryParameters: {'search': 'private'},
        options: Options(
          headers: {
            'CoOkie': 'private',
            'authorization': 'private',
            'x-bili-mid': 'private',
            'range': 'bytes=1-2',
          },
        ),
      );
      expect(result.data, 'done');
      expect(result.realUri.toString(), 'https://cdn.example.test/final');
      expect(result.redirects.map((r) => r.location.path), ['/next', '/final']);
      expect(adapter.requests[1].uri.queryParameters, {'page': '3'});
      expect(adapter.requests[1].headers['cookie'], 'private');
      expect(adapter.requests.last.uri.query, isEmpty);
      expect(adapter.requests.last.headers.values, isNot(contains('private')));
      expect(adapter.requests.last.headers['range'], 'bytes=1-2');
    },
  );

  test(
    'redirect handling rejects downgrades and honours opt-out and hop limits',
    () {
      final opts = RequestOptions(path: target);
      RequestOptions? follow(
        String location,
        RequestOptions request, {
        int status = 301,
      }) {
        return policy.redirect(
          Response(
            statusCode: status,
            requestOptions: request,
            headers: Headers.fromMap({
              'location': [location],
            }),
          ),
        );
      }

      expect(follow('http://other.test', opts), isNull);
      expect(follow('https://user:info@other.test', opts), isNull);
      expect(follow('file:///tmp/file', opts), isNull);
      expect(follow('next', opts, status: 304), isNull);
      expect(follow('next', opts.copyWith(maxRedirects: 0)), isNull);
      expect(follow('next', opts.copyWith(followRedirects: false)), isNull);
      final write = opts.copyWith(method: 'POST', data: 'payload');
      expect(follow('next', write, status: 307), isNull);
      final read = follow('next', write, status: 303)!;
      expect(read.method, 'GET');
      expect(read.data, isNull);
      expect(write.data, 'payload');
    },
  );
}
