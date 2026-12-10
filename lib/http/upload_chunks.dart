import 'dart:typed_data';

/// Rechunk a picked file without requiring a disk path or buffering the video.
Stream<Uint8List> uploadChunks(
  Stream<Uint8List> input, {
  required int size,
  required int chunkSize,
}) async* {
  if (size < 0 || chunkSize <= 0) throw ArgumentError('文件或分片大小无效');
  var remaining = size;
  var chunk = Uint8List(remaining.clamp(0, chunkSize));
  var filled = 0;
  await for (final bytes in input) {
    var offset = 0;
    if (bytes.length > remaining) throw const FormatException('文件大小已变化');
    while (offset < bytes.length) {
      final count = (bytes.length - offset).clamp(0, chunk.length - filled);
      chunk.setRange(filled, filled + count, bytes, offset);
      filled += count;
      offset += count;
      remaining -= count;
      if (filled == chunk.length) {
        yield chunk;
        filled = 0;
        chunk = Uint8List(remaining.clamp(0, chunkSize));
      }
    }
  }
  if (remaining != 0) throw const FormatException('文件读取不完整');
}
