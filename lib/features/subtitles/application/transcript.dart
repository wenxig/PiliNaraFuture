import 'package:collection/collection.dart';

typedef AnalysisTranscript = ({String text, bool isTooLong});

abstract final class Transcript {
  static const warningLength = 20000;
  static final _blankLines = RegExp(r'\n{3,}');
  static final _byFirstUnit = groupBy(
    const [
      '嗯',
      '啊',
      '额',
      '呃',
      '那个',
      '就是说',
      '然后呢',
      '对吧',
      '是吧',
      '对不对',
      '你知道吗',
      '反正就是',
      '基本上',
      '说实话',
    ],
    (String word) => word.codeUnitAt(0),
  );

  /// Keep the original left-to-right matching order. In particular removing a
  /// filler must not create another match across the two remaining fragments.
  static void _writeContent(StringBuffer output, String text) {
    var start = 0;
    for (var index = 0; index < text.length; index++) {
      final candidates = _byFirstUnit[text.codeUnitAt(index)];
      if (candidates == null) continue;
      for (final word in candidates) {
        if (!text.startsWith(word, index)) continue;
        if (index > start) output.write(text.substring(start, index));
        start = index + word.length;
        index = start - 1;
        break;
      }
    }
    if (start == 0) {
      output.write(text);
    } else if (start < text.length) {
      output.write(text.substring(start));
    }
  }

  static final _digits = List.generate(
    60,
    (value) => value.toString().padLeft(2, '0'),
    growable: false,
  );

  /// Timestamps have the same width throughout an entire part.
  static AnalysisTranscript forAnalysis(List<Object?> body) {
    final output = StringBuffer();
    final cues = body.cast<Map<Object?, Object?>>();
    final hasHour = cues.isNotEmpty && (cues.last['from'] as num) >= 3600;
    for (final item in cues) {
      final from = item['from'] as num;
      final content = (item['content'] as String?)?.trim() ?? '';
      if (content.isEmpty) continue;
      final m = _digits[(from % 3600) ~/ 60];
      final s = _digits[(from % 60).toInt()];
      final prefix = hasHour
          ? '${(from ~/ 3600).toString().padLeft(2, '0')}:'
          : '';
      output.write('[$prefix$m:$s] ');
      _writeContent(output, content);
      output.writeln();
    }
    var text = output.toString().trim();
    if (text.contains('\n\n\n')) text = text.replaceAll(_blankLines, '\n\n');
    return (text: text, isTooLong: text.length > warningLength);
  }
}
