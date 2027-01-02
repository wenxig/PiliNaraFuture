import 'package:dio/dio.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/http/transport/executor.dart';

/// Background traffic owns its own recovery. Keep transient failures silent.
void showNetworkFailure(DioException error) {
  final request = error.requestOptions;
  if (error.type == DioExceptionType.cancel ||
      request.responseType == ResponseType.stream) {
    return;
  }
  final uri = request.uri;
  const muted = [
    'heartbeat',
    'history/report',
    'roomEntryAction',
    'seg.so',
    'online/total',
    'site/getCoin',
  ];
  if (uri.host.contains('github') ||
      uri.host.endsWith('.hdslb.com') ||
      uri.host.endsWith('.biliimg.com') ||
      muted.any(uri.path.contains) ||
      (uri.path.contains('skipSegments') && request.method == 'GET')) {
    return;
  }
  transportFailure(error).toast();
}
