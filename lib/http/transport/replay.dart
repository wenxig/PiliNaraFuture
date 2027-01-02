import 'package:dio/dio.dart';
import 'package:http2/http2.dart';

/// The retry count belongs to a single logical read. Never mutate the caller's
/// options, replay a body, or retry a task that has its own persistent schedule.
final class ReplayPolicy {
  const ReplayPolicy(this.count, this.delayMs);

  static const skipRetry = 'skipTransportRetry';
  static const _counter = '_rt';
  static const _managed = 'bili.manualRedirect';

  /// Native clients otherwise follow Location before interceptors can check
  /// the destination. Preserve an explicit opt-out (e.g. resolving b23 links).
  static void manageRedirects(RequestOptions options) {
    if (options.followRedirects &&
        options.responseType != ResponseType.stream) {
      options.followRedirects = false;
      options.extra[_managed] = true;
    }
  }

  final int count;
  final int delayMs;

  static bool _isRead(RequestOptions request) =>
      (request.method == 'GET' || request.method == 'HEAD') &&
      request.data == null &&
      request.responseType != ResponseType.stream;

  ({Duration delay, RequestOptions next})? retry(DioException failure) {
    final request = failure.requestOptions;
    if (failure.response != null ||
        count <= 0 ||
        request.cancelToken?.isCancelled == true ||
        request.extra[skipRetry] == true ||
        !_isRead(request) ||
        failure.error is TransportConnectionException) {
      return null;
    }
    switch (failure.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.unknown:
        final attempt = request.extra[_counter] as int? ?? 0;
        if (attempt < 0 || attempt >= count) return null;
        return (
          delay: Duration(milliseconds: (attempt + 1) * delayMs),
          next: request.copyWith(
            extra: {...request.extra, _counter: attempt + 1},
          ),
        );
      default:
        return null;
    }
  }

  /// A Location replaces the original query. Only an explicit 303 converts a
  /// write to a body-free read. Never forward identity headers across origins.
  RequestOptions? redirect(Response<dynamic> response) {
    final request = response.requestOptions;
    final status = response.statusCode;
    if ((!request.followRedirects && request.extra[_managed] != true) ||
        request.maxRedirects <= 0 ||
        request.cancelToken?.isCancelled == true ||
        request.responseType == ResponseType.stream ||
        !const {301, 302, 303, 307, 308}.contains(status) ||
        (status != 303 && !_isRead(request))) {
      return null;
    }
    final location = response.headers['location']?.singleOrNull;
    if (location == null || location.trim().isEmpty) return null;
    final uri = Uri.tryParse(location);
    if (uri == null) return null;
    final source = request.uri;
    final destination = source.resolveUri(uri);
    if (destination.host.isEmpty ||
        destination.userInfo.isNotEmpty ||
        (destination.scheme != 'https' && destination.scheme != 'http') ||
        (source.scheme == 'https' && destination.scheme != 'https')) {
      return null;
    }

    final next = request.copyWith(
      path: destination.removeFragment().toString(),
      method: request.method == 'HEAD' ? 'HEAD' : 'GET',
      queryParameters: {},
      maxRedirects: request.maxRedirects - 1,
    )..data = null;
    if (source.origin != destination.origin) {
      next.headers.removeWhere(
        (name, _) => !const {
          'accept',
          'accept-encoding',
          'accept-language',
          'range',
          'if-range',
          'user-agent',
        }.contains(name.toLowerCase()),
      );
    } else {
      next.headers.removeWhere(
        (name, _) => const {
          'content-length',
          'content-type',
          'transfer-encoding',
        }.contains(name.toLowerCase()),
      );
    }
    return next;
  }
}
