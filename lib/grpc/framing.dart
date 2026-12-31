import 'dart:typed_data';

import 'package:archive/archive.dart' show GZipEncoder;
import 'package:pilinarafuture/http/transport/codec.dart';

/// A unary gRPC message uses a flag and an unsigned big-endian length. Read
/// only the first frame; a browser adapter can append a trailing status frame.
abstract final class GrpcFrame {
  static Uint8List encode(Uint8List message) {
    final compress = message.length > 64;
    final data = compress ? const GZipEncoder().encodeBytes(message) : message;
    return Uint8List(5 + data.length)
      ..[0] = compress ? 1 : 0
      ..buffer.asByteData(1, 4).setUint32(0, data.length, Endian.big)
      ..setAll(5, data);
  }

  static Uint8List decode(Uint8List frame) {
    if (frame.length < 5 || frame.first > 1) {
      throw const FormatException('Invalid gRPC frame header');
    }
    final length = ByteData.sublistView(frame, 1, 5).getUint32(0, Endian.big);
    if (length > frame.length - 5) {
      throw const FormatException('Truncated gRPC frame');
    }
    final payload = Uint8List.sublistView(frame, 5, 5 + length);
    return frame.first == 1
        ? WireCodec.gzip.decodeBytes(payload, throwOnError: true)
        : payload;
  }
}
