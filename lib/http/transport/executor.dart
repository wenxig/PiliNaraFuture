import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// Protocol code receives typed failures without handling Dio exceptions. Raw
/// clients remain available to features that own a stream or a download retry.
class RequestExecutor {
  RequestExecutor(this.api, {required this._resources});

  final Dio api;
  final Dio Function() _resources;
  late final Dio resources = _resources();

  // Keep Dio's decoding driven by Options.responseType. HTTP failures carry
  // a structured body even for endpoints returning bytes or plain text.
  Future<Response<dynamic>> get(
    String url, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    bool resource = false,
  }) => _execute(
    () => (resource ? resources : api).get<dynamic>(
      url,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    ),
  );

  Future<Response<dynamic>> post(
    String url, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) => _execute(
    () => api.post<dynamic>(
      url,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    ),
  );

  Future<Response<dynamic>> request(
    String url, {
    Map<String, dynamic>? queryParameters,
    Object? data,
    Options? options,
    CancelToken? cancelToken,
  }) => _execute(
    () => api.request<dynamic>(
      url,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    ),
  );

  Future<Response<dynamic>> downloadFile(
    String url,
    String savePath, {
    CancelToken? cancelToken,
  }) => _execute(
    () => resources.download(url, savePath, cancelToken: cancelToken),
  );

  static Future<Response<dynamic>> _execute(
    Future<Response<dynamic>> Function() send,
  ) async {
    try {
      return await send();
    } on DioException catch (error) {
      return TransportFailure(transportFailure(error), error);
    }
  }
}

/// Allow only translated text from this table to reach toasts. In particular,
/// user-selected URLs and native exception messages can contain credentials.
Failure transportFailure(DioException error) {
  final (key, kind) = switch (error.type) {
    DioExceptionType.badCertificate => ('certificate', FailureKind.network),
    DioExceptionType.badResponse => ('server', FailureKind.unavailable),
    DioExceptionType.cancel => ('cancelled', FailureKind.cancelled),
    DioExceptionType.connectionError => ('connection', FailureKind.network),
    DioExceptionType.connectionTimeout => (
      'connectTimeout',
      FailureKind.timeout,
    ),
    DioExceptionType.receiveTimeout => ('receiveTimeout', FailureKind.timeout),
    DioExceptionType.sendTimeout => ('sendTimeout', FailureKind.timeout),
    DioExceptionType.transformTimeout => ('decodeTimeout', FailureKind.timeout),
    DioExceptionType.unknown when error.error is FormatException => (
      'invalid',
      FailureKind.malformed,
    ),
    DioExceptionType.unknown => ('unknown', FailureKind.network),
  };
  return Failure(tr('http.response.$key'), kind: kind);
}
