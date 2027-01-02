import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/observability/performance.dart';

Response<dynamic> _reply(dynamic data) => Response(
  requestOptions: RequestOptions(path: '/local'),
  data: data,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(appPerformance.clear);

  test('endpoint decoders own the payload type, field and nullability', () {
    final response = _reply({
      'code': 0,
      'result': {'a': 12},
    });
    final selected = response.payload(
      (Map<String, dynamic> body) => body['a'] as int,
      field: 'result',
    );
    expect(selected.data, 12);
    expect(response.field<Map<String, dynamic>>('result').data, {'a': 12});
    expect(response.field<int?>(), const Success<int?>(null));
    expect((response.field<int>() as Failure).kind, FailureKind.malformed);
    expect(
      (response.field<String>('result') as Failure).kind,
      FailureKind.malformed,
    );
    final bad = _reply({'code': 0, 'data': 'private'}).field<List<int>>();
    expect((bad as Failure).kind, FailureKind.malformed);
    expect(bad.toString(), isNot(contains('private')));
    expect(response.acknowledge().isSuccess, isTrue);
    expect(response.payload((int? value) => value), const Success<int?>(null));
    expect(response.payload((int value) => value), isA<Failure>());
    expect(response.mapEnvelope((body) => body['code'] as int).data, 0);
  });

  test(
    'business errors retain the exact code without entering the decoder',
    () {
      final response = _reply({'code': -101, 'message': '已失效'});
      var called = false;
      final result = response.payload((dynamic _) => called = true);
      expect(called, isFalse);
      expect(result, const Failure('已失效', code: -101));
      expect(response.acknowledge(), result);
      expect(response.field<int>(), result);
    },
  );

  test('endpoint messages preserve the business code and leave transport failures alone', () {
    final denied = _reply({'code': -352, 'message': 'denied'});
    expect(
      denied.payload(int.parse, messages: const {-352: 'mapped'}),
      const Failure('mapped', code: -352),
    );
    expect(
      denied.acknowledge(fallback: 'fallback'),
      const Failure('denied', code: -352),
    );
    expect(
      _reply({'code': 1}).acknowledge(fallback: 'fallback'),
      const Failure('fallback', code: 1),
    );
    expect(
      (_reply('not a map').acknowledge(fallback: 'fallback') as Failure).kind,
      FailureKind.malformed,
    );
    expect(
      (_reply({
        'code': 0,
      }).mapEnvelope((body) => body['data']['items']) as Failure).kind,
      FailureKind.malformed,
    );
  });

  test('malformed content is classified without echoing the payload', () {
    for (final data in [
      null,
      'private',
      <Object?>[],
      <String, dynamic>{},
      {'code': 'private'},
      {'code': 0, 'data': 'private'},
    ]) {
      final result = _reply(data).payload(int.parse);
      expect((result as Failure).kind, FailureKind.malformed);
      expect(result.toString(), isNot(contains('private')));
    }
  });

  test(
    'transport cancellation survives both value and acknowledgement paths',
    () {
      const cancelled = Failure('cancelled', kind: FailureKind.cancelled);
      final response = TransportFailure(
        cancelled,
        DioException.requestCancelled(
          requestOptions: RequestOptions(),
          reason: null,
        ),
      );
      expect(response.acknowledge(), same(cancelled));
      expect(response.payload((int value) => value), same(cancelled));
      expect(response.data['message'], 'cancelled');
      expect(response.statusCode, -1);
    },
  );

  test(
    'observability records each real decode and never its input or exception',
    () async {
      appPerformance.start();
      _reply({'code': 0, 'data': 'private'})
        ..payload((String value) => value.length)
        ..payload(int.parse);
      _reply({'code': -412}).payload((String value) => value.length);
      await appPerformance.stop();
      final report = appPerformance.report!;
      expect(report.spans.map((span) => (span.operation, span.outcome)), [
        (Operation.decode, Outcome.success),
        (Operation.decode, Outcome.failed),
      ]);
      expect(jsonEncode(report), isNot(contains('private')));
    },
  );
}
