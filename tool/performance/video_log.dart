// Mobile profile transport. Keep every line short enough for logcat, and
// reject incomplete, spliced or repeated process output.
import 'dart:convert';
import 'dart:io';

Iterable<String> videoTraceLines(int index, String contents) sync* {
  final data = base64.encode(gzip.encode(utf8.encode(contents)));
  // The Android Flutter logger truncates messages at 1023 bytes on our
  // profile engine, before they reach logcat. Leave room for all indices.
  const width = 920;
  final count = (data.length + width - 1) ~/ width;
  for (var i = 0; i < count; i++) {
    final end = i + 1 == count ? data.length : (i + 1) * width;
    yield 'PNF_VIDEO $index $i $count ${data.substring(i * width, end)}';
  }
}

List<Map<String, dynamic>> decodeVideoTrace(Iterable<String> lines) {
  final result = <Map<String, dynamic>>[];
  final buffer = StringBuffer();
  var next = 0, count = 0, done = false;
  for (final line in lines) {
    final start = line.indexOf('PNF_VIDEO');
    if (start < 0) continue;
    final fields = line.substring(start).trim().split(' ');
    if (done || fields.first == 'PNF_VIDEO_FAILURE') {
      throw const FormatException('Failed or repeated video profile');
    }
    if (fields case ['PNF_VIDEO_DONE', final total]) {
      if (next != 0 || result.isEmpty || int.parse(total) != result.length) {
        throw const FormatException('Partial video profile');
      }
      done = true;
      continue;
    }
    if (fields case [
      'PNF_VIDEO',
      final index,
      final part,
      final size,
      final chunk,
    ]) {
      if (next == 0) count = int.parse(size);
      if (int.parse(index) != result.length + 1 ||
          int.parse(size) != count ||
          count < 1 ||
          int.parse(part) != next) {
        throw const FormatException('Out of order trace chunk');
      }
      buffer.write(chunk);
      if (++next < count) continue;
      final data = gzip.decode(base64.decode(buffer.toString()));
      final record = jsonDecode(utf8.decode(data));
      if (record is! Map<String, dynamic> ||
          record['fixture'] != 2 ||
          record['complete'] is! bool ||
          record['report'] is! Map<String, dynamic> ||
          record['phases'] is! Map<String, dynamic>) {
        throw const FormatException('Invalid video trace');
      }
      result.add(record);
      buffer.clear();
      next = 0;
      continue;
    }
    throw const FormatException('Malformed video profile');
  }
  if (!done) throw const FormatException('Missing end of video profile');
  return result;
}

void main(List<String> args) {
  if (args.length != 1) throw ArgumentError('Expected a single device log');
  final data = decodeVideoTrace(File(args.single).readAsLinesSync());
  stdout.writeln(jsonEncode(data));
  if (data.any((entry) => entry['complete'] != true)) {
    stderr.writeln(
      'Invalid video sample. Check frame counts, IDs, player state and seek offset.',
    );
    exitCode = 1;
  }
}
