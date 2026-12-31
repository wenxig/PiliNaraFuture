import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/subtitles/application/transcript.dart';

/// Oracle for the text sent by older clients. Keep the regex here so the
/// matcher can be optimized without silently changing prompt contents.
String original(List<Map<String, Object?>> cues) {
  final long = cues.isNotEmpty && (cues.last['from'] as num) >= 3600;
  final result = StringBuffer();
  String pad(int n) => n.toString().padLeft(2, '0');
  for (final cue in cues) {
    final from = cue['from'] as num;
    final value = (cue['content'] as String?)?.trim() ?? '';
    if (value.isEmpty) continue;
    final fields = [
      if (long) from ~/ 3600,
      (from % 3600) ~/ 60,
      (from % 60).toInt(),
    ];
    result.writeln('[${fields.map(pad).join(':')}] $value');
  }
  return result
      .toString()
      .replaceAll(
        RegExp(
          r'(嗯+|啊+|额+|呃+|那个|就是说|然后呢|对吧|是吧|对不对|你知道吗|反正就是|基本上|说实话)',
        ),
        '',
      )
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

void main() {
  test('preserves prompt text across overlapping fillers, blank lines, Unicode and arbitrary hour widths', () {
    final random = Random(7);
    const fragments = [
      ' ',
      '就嗯是说',
      '那个',
      '那个嗯啊',
      '嗯嗯嗯啊',
      '呃呃',
      '额',
      '就是说',
      '然后呢',
      '对吧',
      '是吧',
      '对不对',
      '你知道吗',
      '反正就是',
      '基本上',
      '说实话',
      '0️⃣',
      '😀',
      'a',
      '\n\n',
      '\n嗯\n',
      '\t',
      '\r\n',
      '\u00a0',
      'e\u0301',
      '[10:30]',
      '不同语言',
      '說實話',
      '你知道',
    ];
    for (var batch = 0; batch < 128; batch++) {
      final cues = List<Map<String, Object?>>.generate(
        96,
        (i) => {
          'from': i == 95
              ? [0, 3599.99, 3600, 360000][batch % 4]
              : random.nextDouble() * 7200,
          'content': i % 23 == 0
              ? null
              : List.generate(
                  random.nextInt(14),
                  (_) => fragments[random.nextInt(fragments.length)],
                ).join(),
        },
      );
      expect(
        Transcript.forAnalysis(cues).text,
        original(cues),
        reason: 'batch $batch',
      );
    }
    expect(Transcript.forAnalysis([]).text, isEmpty);
  });

  test('length warning includes timestamps and does not truncate', () {
    for (final count in [20000, 20001]) {
      final item = Transcript.forAnalysis([
        {'from': 0, 'content': 'x' * (count - 8)},
      ]);
      expect(item.text, hasLength(count));
      expect(item.isTooLong, count > 20000);
    }
  });
}
