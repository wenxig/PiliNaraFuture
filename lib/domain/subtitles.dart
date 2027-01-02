import 'dart:convert';
import 'dart:typed_data';

import 'package:pilinarafuture/domain/media_files.dart';

enum SubtitleFormat {
  json('JSON'),
  vtt('WEBVTT'),
  srt('SRT');

  final String label;
  const SubtitleFormat(this.label);
}

abstract final class SubtitleCodec {
  static const _jsonExtensions = ['json', 'bcc'];
  static final extensions = [
    ..._jsonExtensions,
    'vtt',
    'srt',
    'ass',
    MediaFiles.subtitleExt.substring(1),
  ];

  static bool isJson(String name) {
    final path = name.toLowerCase();
    return path.endsWith(MediaFiles.subtitleExt) ||
        _jsonExtensions.any((ext) => path.endsWith('.$ext'));
  }

  /// Round once, then split. Rounding just the fractional part can yield
  /// four-digit milliseconds or a seconds field of 60 at a minute boundary.
  static String _clock(num seconds, String separator) {
    if (!seconds.isFinite) throw const FormatException('Subtitle time');
    final ms = seconds <= 0 ? 0 : (seconds * 1000).round();
    final h = (ms ~/ 3600000).toString().padLeft(2, '0');
    final m = (ms ~/ 60000 % 60).toString().padLeft(2, '0');
    final s = (ms ~/ 1000 % 60).toString().padLeft(2, '0');
    final fraction = (ms % 1000).toString().padLeft(3, '0');
    return '$h:$m:$s$separator$fraction';
  }

  static String webVtt(List<Object?> cues) => _encode(cues, vtt: true);
  static String srt(List<Object?> cues) => _encode(cues, vtt: false);

  static String _encode(List<Object?> cues, {required bool vtt}) {
    final out = StringBuffer(vtt ? 'WEBVTT\n\n' : '');
    final separator = vtt ? '.' : ',';
    for (final (index, cue) in cues.indexed) {
      if (cue case {
        'from': final num from,
        'to': final num to,
        'content': final String text,
      }) {
        if (index > 0) out.write('\n\n');
        if (!vtt) out.writeln(index + 1);
        out
          ..write(_clock(from, separator))
          ..write(' --> ')
          ..writeln(_clock(to, separator))
          ..write(text.trim());
      } else {
        throw const FormatException('Subtitle cue');
      }
    }
    return out.toString();
  }

  static List<Object?> _decode(Uint8List bytes) {
    final Object? data;
    try {
      data = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const FormatException('Subtitle JSON');
    }
    if (data case {'body': final List<Object?> cues}) return cues;
    throw const FormatException('Subtitle body');
  }

  static String fromJson(Uint8List bytes) => webVtt(_decode(bytes));
  static Uint8List exportSrt(Uint8List bytes) =>
      utf8.encode(srt(_decode(bytes)));
}
