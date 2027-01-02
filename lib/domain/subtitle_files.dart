import 'dart:convert';
import 'dart:typed_data';

import 'package:pilinarafuture/domain/subtitles.dart';

typedef _Cue = ({int start, int end, String text});
typedef SubtitleConversion = ({
  Uint8List bytes,
  String name,
  SubtitleFormat format,
});

/// Native decoders still open the original files. Browser text tracks and
/// cross-format exports use the timed dialogue; styling and ASS drawings
/// cannot be represented faithfully in the other formats.
abstract final class SubtitleFiles {
  static Uint8List convert(SubtitleConversion request) {
    final (:bytes, :name, :format) = request;
    final suffix = name.toLowerCase();
    if (SubtitleCodec.isJson(suffix)) {
      return switch (format) {
        .json => bytes,
        .srt => SubtitleCodec.exportSrt(bytes),
        .vtt => utf8.encode(SubtitleCodec.fromJson(bytes)),
      };
    }
    if ((format == .srt && suffix.endsWith('.srt')) ||
        (format == .vtt && suffix.endsWith('.vtt'))) {
      return bytes;
    }
    final String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      throw const FormatException('Subtitle encoding');
    }
    final cues = (suffix.endsWith('.ass') ? _dialogue(text) : _blocks(text))
        .toList();
    if (cues.isEmpty) throw const FormatException('Subtitle timing');
    final ordered = cues.indexed.toList()
      ..sort((a, b) {
        final cmp = a.$2.start.compareTo(b.$2.start);
        return cmp == 0 ? a.$1.compareTo(b.$1) : cmp;
      });
    final body = [
      for (final (_, cue) in ordered)
        {
          'from': cue.start / 1000,
          'to': cue.end / 1000,
          'content': cue.text,
        },
    ];
    return utf8.encode(switch (format) {
      .json => jsonEncode({'body': body}),
      .vtt => SubtitleCodec.webVtt(body),
      .srt => SubtitleCodec.srt(body),
    });
  }

  static final _time = RegExp(
    r'^(?:(\d{1,6}):)?(\d{1,2}):(\d{2})[,.](\d{1,3})$',
  );
  static int? _milliseconds(String stamp) {
    final match = _time.firstMatch(stamp.trim());
    if (match == null) return null;
    final hours = int.parse(match[1] ?? '0');
    final minutes = int.parse(match[2]!);
    final seconds = int.parse(match[3]!);
    if (minutes >= 60 || seconds >= 60) return null;
    return ((hours * 60 + minutes) * 60 + seconds) * 1000 +
        int.parse(match[4]!.padRight(3, '0'));
  }

  static final _space = RegExp(r'\s');
  static Iterable<_Cue> _blocks(String input) sync* {
    final lines = const LineSplitter().convert(input);
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.startsWith('NOTE ') ||
          line == 'NOTE' ||
          line == 'STYLE' ||
          line == 'REGION') {
        while (i < lines.length && lines[i].trim().isNotEmpty) {
          i++;
        }
        continue;
      }
      final arrow = line.indexOf('-->');
      if (arrow < 0) continue;
      final start = _milliseconds(line.substring(0, arrow));
      final end = _milliseconds(
        line.substring(arrow + 3).trim().split(_space).first,
      );
      if (start == null || end == null || end <= start) continue;
      final body = <String>[];
      while (++i < lines.length && lines[i].trim().isNotEmpty) {
        body.add(lines[i]);
      }
      if (body.isNotEmpty) {
        yield (start: start, end: end, text: body.join('\n'));
      }
    }
  }

  static final _drawing = RegExp(r'\\p(\d+)');
  static String _plainText(String line) {
    final text = StringBuffer();
    var drawing = false;
    var pos = 0;
    while (pos < line.length) {
      final left = line.indexOf('{', pos);
      final right = left < 0 ? -1 : line.indexOf('}', left + 1);
      if (right < 0) {
        if (!drawing) text.write(line.substring(pos));
        break;
      }
      if (!drawing) text.write(line.substring(pos, left));
      for (final match in _drawing.allMatches(
        line.substring(left + 1, right),
      )) {
        drawing = match[1] != '0';
      }
      pos = right + 1;
    }
    return text
        .toString()
        .replaceAll(r'\N', '\n')
        .replaceAll(r'\n', '\n')
        .replaceAll(r'\h', '\u00a0')
        .trim();
  }

  static Iterable<_Cue> _dialogue(String input) sync* {
    int startAt = 1, endAt = 2, bodyAt = 9;
    for (final line in const LineSplitter().convert(input)) {
      if (line.startsWith('Format:')) {
        final fields = line
            .substring(7)
            .split(',')
            .map((f) => f.trim().toLowerCase())
            .toList();
        if (fields.last != 'text') continue;
        startAt = fields.indexOf('start');
        endAt = fields.indexOf('end');
        bodyAt = fields.length - 1;
        continue;
      }
      if (!line.startsWith('Dialogue:') || startAt < 0 || endAt < 0) continue;
      final fields = line.substring(9).split(',');
      if (fields.length <= bodyAt) continue;
      final start = _milliseconds(fields[startAt]);
      final end = _milliseconds(fields[endAt]);
      if (start == null || end == null || end <= start) continue;
      final body = _plainText(fields.skip(bodyAt).join(','));
      if (body.isNotEmpty) yield (start: start, end: end, text: body);
    }
  }
}
