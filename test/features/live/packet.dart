import 'dart:typed_data';

Uint8List packet(
  List<int> body, {
  int version = 0,
  int op = 5,
  int header = 16,
}) {
  final bytes = Uint8List(body.length + header);
  ByteData.sublistView(bytes)
    ..setUint32(0, bytes.length)
    ..setUint16(4, header)
    ..setUint16(6, version)
    ..setUint32(8, op)
    ..setUint32(12, 1);
  bytes.setAll(header, body);
  return bytes;
}
