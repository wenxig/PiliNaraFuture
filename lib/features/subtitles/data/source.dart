import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/codec.dart';
import 'package:pilinarafuture/http/transport/executor.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';

final subtitleSource = SubtitleSource(() => biliHttp);

/// Only the media client knows about content encoding or credentials.
final class SubtitleSource {
  const SubtitleSource(this._client);
  final RequestExecutor Function() _client;

  Future<List<Object?>?> body(String url, {CancelToken? cancelToken}) async {
    final res = await _client().get(
      url.http2https,
      resource: true,
      cancelToken: cancelToken,
    );
    return switch (res.data) {
      {'body': final List<Object?> cues} => cues,
      _ => null,
    };
  }

  Future<Uint8List?> bytes(String url, {CancelToken? cancelToken}) async {
    final res = await _client().resources.get<Uint8List>(
      url.http2https,
      cancelToken: cancelToken,
      options: Options(
        responseType: .bytes,
        headers: Constants.baseHeaders,
        extra: {'account': const NoAccount()},
      ),
    );
    if (res.statusCode != 200 || res.data == null) return null;
    return WireCodec.bytes(res.data!, res.headers.map);
  }
}
