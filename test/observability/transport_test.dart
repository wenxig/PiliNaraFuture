import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/bili_client.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/retry_interceptor.dart';
import 'package:pilinarafuture/observability/performance.dart';

class _Local implements HttpClientAdapter {
  int attempts = 0;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    attempts++;
    if (options.path.contains('cancel')) {
      throw DioException.requestCancelled(
        requestOptions: options,
        reason: 'sensitive',
      );
    }
    if (options.path.contains('retry') && attempts == 1) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString('sensitive', 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(appPerformance.clear);

  test('failed attempt, retry, and business error are distinct', () async {
    final local = _Local();
    final api = createBiliClient()..httpClientAdapter = local;
    api.interceptors.add(RetryInterceptor(api, 1, 1));
    addTearDown(api.close);
    appPerformance.start();
    final state = await observeLoad<int>(Operation.page, () async {
      final result = await api.get<String>(
        'https://example.test/retry?user=sensitive',
      );
      expect(result.data, 'sensitive');
      expect(result.requestOptions.extra.keys, ['_rt']);
      return const Failure('sensitive');
    });
    expect(state.isSuccess, isFalse);
    await appPerformance.stop();
    final report = appPerformance.report!;
    expect(local.attempts, 2);
    expect(report.spans.map((s) => (s.operation, s.outcome, s.parent)), [
      (Operation.page, Outcome.failed, null),
      (Operation.api, Outcome.failed, 0),
      (Operation.retry, Outcome.success, 0),
      (Operation.api, Outcome.success, 2),
    ]);
    expect(jsonEncode(report), isNot(contains('sensitive')));
  });

  test('a cancelled stream has no successful latency sample', () async {
    final resource = createResourceClient()..httpClientAdapter = _Local();
    addTearDown(resource.close);
    appPerformance.start();
    await expectLater(
      resource.get<ResponseBody>(
        'https://example.test/cancel',
        options: Options(responseType: ResponseType.stream),
      ),
      throwsA(isA<DioException>()),
    );
    await appPerformance.stop();
    final report = appPerformance.report!;
    expect(report.spans.single.operation, Operation.resource);
    expect(report.spans.single.outcome, Outcome.cancelled);
    expect(report.operations[Operation.resource]!.duration.count, 0);
  });
  test('cancelled feature reads do not count as a failed operation', () async {
    appPerformance.start();
    final ignored = await observeLoad<int>(
      Operation.page,
      () async => const Failure(null, kind: FailureKind.cancelled),
    );
    await appPerformance.stop();
    expect(ignored, isNot(const Failure(null)));
    expect(appPerformance.report!.spans.single.outcome, Outcome.cancelled);
    expect(const Success<int>(1), const Success<num>(1));
    expect(const Success<num>(1), const Success<int>(1));
  });
}
