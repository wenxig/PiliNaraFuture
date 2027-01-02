import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/app/network_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/transport/executor.dart';
import 'package:pilinarafuture/http/transport/response.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'executor routes raw requests and creates the resource pool once',
    () async {
      final methods = <String>[];
      Dio client(String pool) {
        final dio = Dio();
        addTearDown(dio.close);
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              methods.add('$pool ${options.method}');
              handler.resolve(
                Response(requestOptions: options, data: {'code': 0}),
              );
            },
          ),
        );
        return dio;
      }

      var created = 0;
      final executor = RequestExecutor(
        client('api'),
        resources: () {
          created++;
          return client('resource');
        },
      );
      final response = await executor.get(
        '/video',
        queryParameters: {'page': 3},
      );
      expect(response.requestOptions.queryParameters, {'page': 3});
      expect(response.acknowledge().isSuccess, isTrue);
      final post = await executor.post('/video', data: {'body': true});
      expect(post.requestOptions.data, {'body': true});
      await executor.request('/other', options: Options(method: 'HEAD'));
      expect(created, 0);
      await executor.get('/image', resource: true);
      await executor.get('/image', resource: true);
      expect(created, 1);
      expect(methods, [
        'api GET',
        'api POST',
        'api HEAD',
        'resource GET',
        'resource GET',
      ]);
    },
  );

  test('every transport failure has a fixed message and classification', () {
    final options = RequestOptions(path: 'https://test.invalid/?key=private');
    for (final type in DioExceptionType.values) {
      final error = DioException(
        requestOptions: options,
        type: type,
        error: 'private',
        message: 'private',
      );
      final result = transportFailure(error);
      expect(result.errMsg, isNotEmpty);
      expect(result.errMsg, isNot(contains('private')));
      expect(result.kind, switch (type) {
        DioExceptionType.cancel => FailureKind.cancelled,
        DioExceptionType.badResponse => FailureKind.unavailable,
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.transformTimeout ||
        DioExceptionType.receiveTimeout => FailureKind.timeout,
        _ => FailureKind.network,
      });
    }
    final malformed = DioException(
      requestOptions: options,
      error: const FormatException('private'),
    );
    expect(transportFailure(malformed).kind, FailureKind.malformed);
    expect(transportFailure(malformed).errMsg, isNot(contains('private')));
  });

  test(
    'cancelled reads, writes and custom requests never reach feedback',
    () async {
      final api = Dio();
      addTearDown(api.close);
      final executor = RequestExecutor(api, resources: () => api);
      final token = CancelToken()..cancel('private');
      for (final result in await Future.wait([
        executor.get('/a', cancelToken: token),
        executor.post('/b', cancelToken: token),
        executor.request('/c', cancelToken: token),
        executor.get('/d', cancelToken: token, resource: true),
      ])) {
        expect(result.failure!.kind, FailureKind.cancelled);
        expect(result.data.toString(), isNot(contains('private')));
      }
      showNetworkFailure(token.cancelError!);
    },
  );
}
