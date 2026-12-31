import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';

/// Keeps the typed cause attached to failed transports. Custom protocol
/// handlers can still inspect the HTTP status and the original request.
final class TransportFailure extends Response<dynamic> {
  TransportFailure(this.failure, DioException cause)
    : super(
        requestOptions: cause.requestOptions,
        statusCode: cause.response?.statusCode ?? -1,
        data: {'message': failure.errMsg},
      );

  final Failure failure;
}

Failure _malformed() =>
    Failure(tr('http.response.invalid'), kind: FailureKind.malformed);

/// Common Bilibili envelope. A successful response may legitimately have no
/// payload, so only the concrete endpoint can decide whether null is valid.
extension BiliResponse on Response<dynamic> {
  Failure? get failure {
    if (this case TransportFailure(:final failure)) return failure;
    final body = data;
    if (body is! Map || body['code'] is! int) return _malformed();
    final code = body['code'] as int;
    return code == 0 ? null : Failure(body['message']?.toString(), code: code);
  }

  LoadingState<void> acknowledge() => failure ?? const Success(null);

  LoadingState<T> payload<T, R>(
    T Function(R value) decode, {
    String field = 'data',
  }) => mapEnvelope((body) => decode(body[field] as R));

  LoadingState<T> mapEnvelope<T>(T Function(Map<String, dynamic> body) decode) {
    if (failure case final problem?) return problem;
    return decodePayload(() => decode(data as Map<String, dynamic>));
  }
}

LoadingState<T> decodePayload<T>(T Function() decode) {
  try {
    return Success(appPerformance.measureSync(Operation.decode, decode));
  } on Failure catch (problem) {
    return problem;
  } on FormatException {
    return _malformed();
  } on TypeError {
    return _malformed();
  } on ArgumentError {
    return _malformed();
  } on StateError {
    return _malformed();
  }
}
