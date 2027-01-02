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

Failure malformedResponse() =>
    Failure(tr('http.response.invalid'), kind: FailureKind.malformed);

/// Common Bilibili envelope. A successful response may legitimately have no
/// payload, so only the concrete endpoint can decide whether null is valid.
extension BiliResponse on Response<dynamic> {
  Failure? get failure {
    if (this case TransportFailure(:final failure)) return failure;
    final body = data;
    if (body is! Map || body['code'] is! int) return malformedResponse();
    final code = body['code'] as int;
    return code == 0 ? null : Failure(body['message']?.toString(), code: code);
  }

  Failure? _problem(Map<int, String> messages, String? fallback) {
    final error = failure;
    if (error == null || error.kind != FailureKind.business) return error;
    final message = messages[error.code] ?? error.errMsg ?? fallback;
    return message == error.errMsg ? error : Failure(message, code: error.code);
  }

  LoadingState<void> acknowledge({String? fallback}) =>
      _problem(const {}, fallback) ?? const Success(null);

  LoadingState<T> field<T>([String key = 'data']) => mapEnvelope(
    (body) => body[key] as T,
  );

  LoadingState<T> payload<T, R>(
    T Function(R value) decode, {
    String field = 'data',
    Map<int, String> messages = const {},
    String? fallback,
  }) => mapEnvelope(
    (body) => decode(body[field] as R),
    messages: messages,
    fallback: fallback,
  );

  LoadingState<T> mapEnvelope<T>(
    T Function(Map<String, dynamic> body) decode, {
    Map<int, String> messages = const {},
    String? fallback,
  }) {
    if (_problem(messages, fallback) case final problem?) return problem;
    return decodePayload(() => decode(data as Map<String, dynamic>));
  }
}

LoadingState<T> decodePayload<T>(T Function() decode) {
  try {
    return Success(appPerformance.measureSync(Operation.decode, decode));
  } on Failure catch (problem) {
    return problem;
  } on FormatException {
    return malformedResponse();
  } on NoSuchMethodError {
    return malformedResponse();
  } on TypeError {
    return malformedResponse();
  } on ArgumentError {
    return malformedResponse();
  } on StateError {
    return malformedResponse();
  }
}
