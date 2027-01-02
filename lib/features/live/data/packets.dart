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
    void Function(RoomPacket) emit,
    void Function() authenticated,
  ) {
    final batch = LiveBatch(bytes, emit, authenticated)..read();
    return batch.complete;
  }
}

/// Reads a websocket frame in bounded steps. Only one nested (decompressed)
/// frame is legal. The cursor holds bytes, never an expanding list of maps.
final class LiveBatch {
  LiveBatch(Uint8List bytes, this.emit, this.authenticated, {this.rejected})
    : _bytes = bytes,
      _data = ByteData.sublistView(bytes);

  final void Function(RoomPacket) emit;
  final void Function() authenticated;
  final void Function()? rejected;
  Uint8List _bytes;
  ByteData _data;
  int _offset = 0;
  ({Uint8List bytes, ByteData data, int offset})? _outer;
  bool complete = true;
  bool _cancelled = false;
  bool get pending =>
      !_cancelled && (_offset < _data.lengthInBytes || _outer != null);

  void cancel() => _cancelled = true;

  void read({int? limit}) {
    assert(limit == null || limit > 0);
    var count = 0;
    while (!_cancelled) {
      final data = _data;
      final offset = _offset;
      if (offset >= data.lengthInBytes) {
        final outer = _outer;
        if (outer == null) return;
        _bytes = outer.bytes;
        _data = outer.data;
        _offset = outer.offset;
        _outer = null;
        continue;
      }
      if (limit != null && count >= limit) return;
      count++;
      if (data.lengthInBytes - offset < LivePackets._header) {
        complete = false;
        _offset = data.lengthInBytes;
        continue;
      }
      final size = data.getUint32(offset);
      final header = data.getUint16(offset + 4);
      final end = offset + size;
      if (header < LivePackets._header ||
          size < header ||
          end > data.lengthInBytes) {
        complete = false;
        _offset = data.lengthInBytes;
        continue;
      }
      final operation = data.getUint32(offset + 8);
      final version = data.getUint16(offset + 6);
      _offset = end;
      if (operation == 3) continue;
      final body = offset + header;
      if (body == end) {
        if (operation == 8) authenticated();
        continue;
      }
      final bytes = _bytes;
      if (version == 0 || version == 1) {
        Object? value;
        try {
          value = jsonDecode(utf8.decoder.convert(bytes, body, end));
        } on FormatException {
          complete = false;
          if (operation == 8) rejected?.call();
          continue;
        }
        if (operation == 8) {
          if (value is RoomPacket && value['code'] == 0) {
            authenticated();
          } else {
            complete = false;
            rejected?.call();
          }
        } else if (value is RoomPacket) {
          emit(value);
        }
        continue;
      }
      if (_outer != null || (version != 2 && version != 3) || operation == 8) {
        complete = false;
        if (operation == 8) rejected?.call();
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
      _outer = (bytes: _bytes, data: data, offset: end);
      _bytes = batch;
      _data = ByteData.sublistView(batch);
      _offset = 0;
    }
  }
}
