import 'package:dio/dio.dart';

import 'package:pilinarafuture/observability/performance.dart';

/// Measures one transport attempt, up to response headers for streams.
/// A weak association keeps trace state out of the request and its copies.
final class PerformanceInterceptor extends Interceptor {
  PerformanceInterceptor.api() : _operation = Operation.api;
  PerformanceInterceptor.resource() : _operation = Operation.resource;

  final Operation _operation;
  final _pending = Expando<TraceSpan>();

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final span = appPerformance.begin(_operation);
    if (span != null) _pending[options] = span;
    handler.next(options);
  }

  void _finish(RequestOptions options, Outcome outcome) {
    final span = _pending[options];
    if (span == null) return;
    _pending[options] = null;
    span.end(outcome);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    _finish(response.requestOptions, Outcome.success);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _finish(
      err.requestOptions,
      err.type == DioExceptionType.cancel ? Outcome.cancelled : Outcome.failed,
    );
    handler.next(err);
  }
}
