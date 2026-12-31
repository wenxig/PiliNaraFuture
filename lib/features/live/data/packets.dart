import 'dart:convert';
import 'dart:typed_data';

import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/http/transport/codec.dart';

/// Wire format of the existing live message subscription. A websocket frame can
/// contain many packets. A compressed packet contains another batch of packets.
abstract final class LivePackets {
  static const _header = 16;

  static Uint8List auth({
    required int roomId,
    required int userId,
    required String token,
  }) => _packet(
    7,
    1,
    utf8.encode(
      jsonEncode({
        'roomid': roomId,
        'uid': userId,
        'protover': 3,
        'platform': 'web',
        'type': 2,
        'key': token,
      }),
    ),
  );

  static Uint8List heartbeat(int sequence) => _packet(2, sequence, const []);

  static Uint8List _packet(int operation, int sequence, List<int> body) {
    final bytes = Uint8List(_header + body.length);
    ByteData.sublistView(bytes)
      ..setUint32(0, bytes.length)
      ..setUint16(4, _header)
      ..setUint16(6, 1)
      ..setUint32(8, operation)
      ..setUint32(12, sequence);
    bytes.setAll(_header, body);
    return bytes;
  }

  /// Process valid siblings even when a payload fails to decode. A broken
  /// length leaves no reliable next boundary so terminate only that batch.
  static bool decode(
    Uint8List bytes,
    void Function(RoomEvent) emit,
    void Function() authenticated,
  ) => _batch(bytes, emit, authenticated, compressed: false);

  static bool _batch(
    Uint8List bytes,
    void Function(RoomEvent) emit,
    void Function() authenticated, {
    required bool compressed,
  }) {
    final data = ByteData.sublistView(bytes);
    var complete = true;
    for (var offset = 0; offset < bytes.length;) {
      if (bytes.length - offset < _header) return false;
      final size = data.getUint32(offset);
      final header = data.getUint16(offset + 4);
      final end = offset + size;
      if (header < _header || size < header || end > bytes.length) return false;
      final body = offset + header;
      final version = data.getUint16(offset + 6);
      final operation = data.getUint32(offset + 8);
      offset = end;
      if (operation == 3) continue;
      if (operation == 8) authenticated();
      if (body == end) continue;
      if (version == 0 || version == 1) {
        Object? value;
        try {
          value = jsonDecode(utf8.decoder.convert(bytes, body, end));
        } on FormatException {
          complete = false;
          continue;
        }
        if (value is RoomEvent) emit(value);
        continue;
      }
      if (compressed || (version != 2 && version != 3)) {
        complete = false;
        continue;
      }
      final payload = Uint8List.sublistView(bytes, body, end);
      final Uint8List batch;
      try {
        batch = version == 2
            ? WireCodec.zlib.decodeBytes(payload, throwOnError: true)
            : WireCodec.brotli(payload);
      } catch (_) {
        complete = false;
        continue;
      }
      if (!_batch(batch, emit, authenticated, compressed: true)) {
        complete = false;
      }
    }
    return complete;
  }
}
