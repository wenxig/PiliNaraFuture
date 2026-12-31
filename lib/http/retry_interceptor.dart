import 'dart:async';

import 'package:dio/dio.dart';
import 'package:pilinarafuture/http/transport/replay.dart';
import 'package:pilinarafuture/observability/performance.dart';

final class RetryInterceptor extends Interceptor {
  RetryInterceptor(this._client, int count, int delay)
    : _policy = ReplayPolicy(count, delay);

  static const skipTransportRetry = ReplayPolicy.skipRetry;
  final Dio _client;
  final ReplayPolicy _policy;

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response case final response?) {
      final next = _policy.redirect(response);
      if (next != null) {
        _send(next, handler, redirect: response.statusCode);
        return;
      }
    } else if (_policy.retry(err) case final retry?) {
      _send(retry.next, handler, delay: retry.delay);
      return;
    }
    handler.next(err);
  }

  Future<void> _send(
    RequestOptions next,
    ErrorInterceptorHandler handler, {
    Duration? delay,
    int? redirect,
  }) async {
    try {
      final token = next.cancelToken;
      if (delay != null) await _wait(delay, token);
      if (token?.cancelError case final error?) throw error;
      final response = redirect == null
          ? await appPerformance.measure(
              Operation.retry,
              () => _client.fetch(next),
            )
          : await _client.fetch(next);
      if (redirect != null) {
        response
          ..redirects = [
            RedirectRecord(redirect, next.method, next.uri),
            ...response.redirects,
          ]
          ..isRedirect = true;
      }
      handler.resolve(response);
    } on DioException catch (error) {
      // The nested fetch ran the remaining interceptors already.
      handler.reject(error);
    } catch (error, stack) {
      handler.reject(
        DioException(requestOptions: next, error: error, stackTrace: stack),
      );
    }
  }

  static Future<void> _wait(Duration delay, CancelToken? token) {
    if (token == null) return Future<void>.delayed(delay);
    if (token.isCancelled) return Future.value();
    final ready = Completer<void>();
    final timer = Timer(delay, ready.complete);
    token.whenCancel.then((_) {
      if (ready.isCompleted) return;
      timer.cancel();
      ready.complete();
    });
    return ready.future;
  }

  RetryInterceptor copyWith({Dio? client, int? count, int? delay}) =>
      .new(client ?? _client, count ?? _policy.count, delay ?? _policy.delayMs);
}
