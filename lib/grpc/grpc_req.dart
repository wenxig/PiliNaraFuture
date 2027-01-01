import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode, compute;
import 'package:protobuf/protobuf.dart' show GeneratedMessage;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/rpc.pb.dart';
import 'package:pilinarafuture/grpc/framing.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';

abstract final class GrpcReq {
  static const _isolateSize = 256 * 1024;

  static final options = Options(
    contentType: 'application/grpc',
    responseType: ResponseType.bytes,
  );

  static T _parse<T>((Uint8List, T Function(Uint8List)) args) =>
      args.$2(GrpcFrame.decode(args.$1));

  static Failure _invalid() =>
      Failure(tr('http.response.invalid'), kind: FailureKind.malformed);

  static Future<LoadingState<T>> request<T extends GeneratedMessage>(
    String url,
    GeneratedMessage request,
    T Function(Uint8List) grpcParser, {
    bool isolate = false,
    CancelToken? cancelToken,
  }) => observeLoad(
    Operation.grpc,
    () => _request(url, request, grpcParser, isolate, cancelToken),
  );

  static Future<LoadingState<T>> _request<T extends GeneratedMessage>(
    String url,
    GeneratedMessage request,
    T Function(Uint8List) grpcParser,
    bool isolate,
    CancelToken? cancelToken,
  ) async {
    final response = await biliHttp.post(
      HttpString.appBaseUrl + url,
      data: GrpcFrame.encode(request.writeToBuffer()),
      options: options,
      cancelToken: cancelToken,
    );

    if (cancelToken?.isCancelled == true) {
      return const Failure(null, kind: FailureKind.cancelled);
    }
    if (response case TransportFailure(:final failure)) return failure;
    if (response.data case final Map<Object?, Object?> map) {
      return Failure(map['message']?.toString());
    }

    if (response.headers.value('Grpc-Status') == '0') {
      final data = response.data;
      if (data is! Uint8List) return _invalid();
      return observeLoad(Operation.decode, () async {
        try {
          final value = isolate && data.length > _isolateSize
              ? await compute(_parse<T>, (data, grpcParser))
              : _parse<T>((data, grpcParser));
          return Success(value);
        } catch (_) {
          return _invalid();
        }
      });
    } else {
      try {
        int? code;
        String msg = response.headers.value('Grpc-Status-Details-Bin') ?? '';
        if (msg.isNotEmpty) {
          final padding = -msg.length & 3;
          if (padding != 0) {
            msg += '=' * padding;
          }
          final msgBytes = base64Decode(msg);
          try {
            final grpcMsg = Status.fromBuffer(msgBytes);
            final details = grpcMsg.details
                .map((e) => Status.fromBuffer(e.value))
                .toList();
            code = details.firstOrNull?.code;
            // UNKNOWN : -400 : msg
            final errMsg = details.map((e) => e.message).join('\n');
            msg = kDebugMode
                ? 'CODE: ${grpcMsg.code}(${grpcMsg.message})\n'
                      'MSG: $errMsg'
                : errMsg;
          } catch (e) {
            msg = utf8.decode(msgBytes, allowMalformed: true);
          }
        }
        return Failure(msg, code: code);
      } catch (_) {
        return _invalid();
      }
    }
  }
}
