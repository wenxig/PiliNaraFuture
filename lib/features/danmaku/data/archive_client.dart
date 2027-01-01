import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/danmaku/domain/archive_request.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/bili_client.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/retry_interceptor.dart';
import 'package:pilinarafuture/http/transport/codec.dart';

/// Special packs use a credential-free client with automatic decompression.
final class ArchiveClient {
  CancelToken? _active;
  bool _closed = false;
  Dio? _cdn;
  Dio get _packs => _cdn ??= createResourceClient(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  void close() {
    _closed = true;
    _active?.cancel();
    _cdn?.close(force: true);
  }

  Future<List<int>> fetch(ArchiveRequest request) async {
    if (_closed || _active != null) throw StateError('Inactive archive client');
    final cancel = _active = CancelToken();
    try {
      return await _read(request, cancel);
    } finally {
      _active = null;
    }
  }

  Future<List<int>> _read(ArchiveRequest request, CancelToken cancel) async {
    final cdn = request is ArchivePack;
    final options = Options(
      responseType: ResponseType.bytes,
      validateStatus: (_) => true,
      extra: cdn
          ? null
          : {
              'account': activeAccounts.main,
              RetryInterceptor.skipTransportRetry: true,
            },
    );

    final response = switch (request) {
      ArchiveManifest(:final cid) => await biliHttp.get(
        Api.danmakuView,
        options: options,
        cancelToken: cancel,
        queryParameters: {'type': 1, 'oid': cid},
      ),
      ArchiveSnapshot(:final cid, :final day) => await biliHttp.get(
        Api.danmakuSnapshot,
        options: options,
        cancelToken: cancel,
        queryParameters: {'type': 1, 'oid': cid, 'date': day},
      ),
      ArchivePack(:final url) => await _packs.get<dynamic>(
        url,
        options: options,
        cancelToken: cancel,
      ),
    };
    return archivePayload(response, cdn: cdn);
  }
}

List<int> archivePayload(Response<dynamic> response, {bool cdn = false}) {
  final status = response.statusCode ?? 0;
  if (status != 200) {
    final retry = response.headers.value('retry-after');
    Duration? delay;
    if (retry != null) {
      final seconds = int.tryParse(retry);
      if (seconds != null) {
        delay = Duration(seconds: seconds);
      } else {
        try {
          delay = HttpDate.parse(retry).difference(DateTime.now());
        } on FormatException {
          /* use backoff */
        }
      }
    }
    throw ArchiveFailure(status, '请求失败（HTTP $status）', delay);
  }
  final raw = response.data;
  final type = response.headers.value('content-type')?.toLowerCase() ?? '';
  if (raw is! List<int>) throw const FormatException('弹幕响应格式错误');
  // 主客户端关闭了自动解压，Dio 的 bytes 模式也会跳过 responseDecoder。
  // CDN 使用默认客户端，浏览器传输层同样已经解压。
  final data = cdn || kIsWeb ? raw : WireCodec.bytes(raw, response.headers.map);
  if (type.contains('json') || (data.isNotEmpty && data.first == 123)) {
    final json = jsonDecode(utf8.decode(data));
    throw ArchiveFailure(
      json['code'] as int? ?? -1,
      json['message']?.toString() ?? '历史弹幕请求失败',
    );
  }
  if (!type.contains('octet-stream') && !type.contains('protobuf')) {
    throw const FormatException('需要 protobuf 弹幕响应');
  }
  return data;
}
