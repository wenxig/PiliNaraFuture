import 'dart:typed_data';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:pilinarafuture/storage/replace_file.dart';
import 'package:synchronized/synchronized.dart';

/// Serialized reads, appends, rotation and truncation of the local diagnostics
/// file. Each operation closes its handles and a failed open is retryable.
final class JsonLog {
  JsonLog(
    this._locate, {
    this.maxBytes = 2 * 1024 * 1024,
    this.maxEntryBytes = 128 * 1024,
  }) : assert(maxEntryBytes >= 128 && maxEntryBytes <= maxBytes ~/ 2);

  final Future<File> Function() _locate;
  final int maxBytes;
  final int maxEntryBytes;
  final _lock = Lock();

  Future<void> append(
    Map<String, dynamic> report,
  ) => _lock.synchronized(() async {
    var bytes = utf8.encode('${jsonEncode(report)}\n');
    if (bytes.length > maxEntryBytes) {
      final time = report['dateTime'];
      bytes = utf8.encode(
        '${jsonEncode({
          'error': '日志条目过大，内容已省略',
          if (time is String && time.length <= 32 && DateTime.tryParse(time) != null) 'dateTime': time,
        })}\n',
      );
    }
    final file = await _locate();
    final writer = await file.open(mode: FileMode.append);
    late final int length;
    try {
      length = await writer.length();
      if (length > 0) {
        await writer.setPosition(length - 1);
        // Keep an interrupted final entry separate from the next JSON object.
        if (await writer.readByte() != 10) {
          bytes = Uint8List.fromList([10, ...bytes]);
        }
      }
      if (length + bytes.length <= maxBytes) {
        await writer.writeFrom(bytes);
        await writer.flush();
        return;
      }
    } finally {
      await writer.close();
    }
    final previous = await _tail(file, length, maxBytes ~/ 2);
    // Keep the original file if a disk error interrupts rotation.
    await replaceBytes(file, [...previous, ...bytes]);
  });

  /// A garbage prefix left by an interrupted write cannot mask later reports.
  Future<List<int>> _tail(File file, int length, int limit) async {
    final start = math.max(0, length - limit);
    final reader = await file.open();
    try {
      await reader.setPosition(start);
      final data = await reader.read(limit);
      if (start == 0) return data;
      final boundary = data.indexOf(10);
      return boundary < 0 ? const [] : data.sublist(boundary + 1);
    } finally {
      await reader.close();
    }
  }

  Future<List<String>> read() => _lock.synchronized(() async {
    final file = await _locate();
    late final List<int> bytes;
    try {
      bytes = await _tail(file, await file.length(), maxBytes);
    } on PathNotFoundException {
      return <String>[];
    }
    return const LineSplitter().convert(
      utf8.decode(bytes, allowMalformed: true),
    );
  });

  Future<void> clear() => _lock.synchronized(() async {
    final file = await _locate();
    await file.writeAsBytes(const [], flush: true);
  });

  Future<void> flush() => _lock.synchronized(() {});
}
