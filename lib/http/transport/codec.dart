import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart' show GZipDecoder, ZLibDecoder;
import 'package:brotli/brotli.dart';
import 'package:dio/dio.dart';

/// The native transport disables automatic decompression. The browser bridge
/// strips Content-Encoding on decoded bodies. Never infer encoding from magic
/// bytes, as protobuf and compressed media may themselves start with a header.
abstract final class WireCodec {
  static const gzip = GZipDecoder();
  static const zlib = ZLibDecoder();
  static const _brotli = BrotliDecoder();

  static Uint8List brotli(List<int> bytes) => _typed(_brotli.convert(bytes));

  static Uint8List _typed(List<int> bytes) =>
      bytes is Uint8List ? bytes : Uint8List.fromList(bytes);

  static Uint8List bytes(List<int> raw, Map<String, List<String>> headers) {
    final encodings =
        headers['content-encoding'] ??
        headers.entries
            .where((e) => e.key.toLowerCase() == 'content-encoding')
            .firstOrNull
            ?.value;
    if (encodings == null || encodings.isEmpty || raw.isEmpty) {
      return _typed(raw);
    }
    List<int> result = raw;
    for (final value in encodings.reversed) {
      for (final token in value.split(',').reversed) {
        result = switch (token.trim().toLowerCase()) {
          'gzip' || 'x-gzip' => gzip.decodeBytes(result, throwOnError: true),
          'deflate' => zlib.decodeBytes(result, throwOnError: true),
          'br' => brotli(result),
          'identity' || '' => result,
          _ => throw const FormatException('Unsupported content encoding'),
        };
      }
    }
    return _typed(result);
  }

  static String text(
    List<int> data,
    RequestOptions options,
    ResponseBody body,
  ) => utf8.decode(bytes(data, body.headers), allowMalformed: true);
}
