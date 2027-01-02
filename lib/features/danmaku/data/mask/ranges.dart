import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/content_range.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

final class DanmakuMaskRange {
  const DanmakuMaskRange({required this.bytes, required this.totalLength});

  final Uint8List bytes;
  final int totalLength;
}

typedef DanmakuMaskRangeLoader = Future<DanmakuMaskRange> Function(
  String url,
  int start,
  int end,
  CancelToken cancelToken,
);

final class DanmakuMaskTransientException implements Exception {
  const DanmakuMaskTransientException(this.statusCode);

  final int? statusCode;

  @override
  String toString() => 'Transient webmask request failure: $statusCode';
}

Future<DanmakuMaskRange> loadMaskRange(
  String url,
  int start,
  int end,
  CancelToken cancelToken,
) async {
  final response = await biliHttp.get(
    url,
    resource: true,
    options: Options(
      responseType: ResponseType.bytes,
      headers: {
        'range': 'bytes=$start-$end',
        'accept-encoding': 'identity',
      },
      extra: {'account': const NoAccount()},
    ),
    cancelToken: cancelToken,
  );
  final statusCode = response.statusCode;
  if (statusCode == -1 ||
      statusCode == 408 ||
      statusCode == 429 ||
      (statusCode != null && statusCode >= 500 && statusCode < 600)) {
    throw DanmakuMaskTransientException(statusCode);
  }
  if (statusCode != 206 || response.data == null) {
    throw const FormatException('Webmask server did not return a byte range');
  }

  return decodeMaskRange(
    start,
    end,
    response.headers.value('content-range'),
    response.data! as List<int>,
  );
}

DanmakuMaskRange decodeMaskRange(
  int start,
  int end,
  String? header,
  List<int> bytes,
) {
  final range = parseContentRange(header);
  if (range == null ||
      range.start != start ||
      range.end != end ||
      range.total == null) {
    throw const FormatException('Invalid webmask Content-Range');
  }
  if (bytes.length != end - start + 1) {
    throw const FormatException('Invalid webmask range length');
  }
  return DanmakuMaskRange(
    bytes: bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    totalLength: range.total!,
  );
}
