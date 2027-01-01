import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/performance/video_log.dart';

void main() {
  final rng = Random(23);
  final trace = {
    'fixture': 2,
    'phases': {
      'seek': {'idCount': 5000},
    },
    'report': {'frames': List.generate(3600, (_) => rng.nextInt(300000))},
    'complete': true,
  };
  final first = videoTraceLines(1, jsonEncode(trace)).toList();
  final second = videoTraceLines(
    2,
    jsonEncode({...trace, 'complete': false}),
  ).toList();
  const end = 'PNF_VIDEO_DONE 2';

  test('mobile profile round trip keeps incomplete diagnostics explicit', () {
    expect(first.length, greaterThan(1));
    expect(first.every((line) => utf8.encode(line).length <= 1023), isTrue);
    final rows = decodeVideoTrace([
      for (final l in first) '100.000 999 I flutter: $l',
      'system line',
      ...second,
      end,
    ]);
    expect(rows, [
      trace,
      {...trace, 'complete': false},
    ]);
  });

  test('reject incomplete, repeated, failed and mixed process output', () {
    for (final lines in [
      <String>[],
      ['PNF_VIDEO_DONE 0'],
      [...first, ...second],
      [...first, end],
      [...first, ...second, end, end],
      [...first, ...second, 'PNF_VIDEO_FAILURE Error', end],
      [...first, ...second.take(1), end],
      [...first, ...second.skip(1), end],
      [
        first.first.substring(0, first.first.length - 4),
        ...first.skip(1),
        ...second,
        end,
      ],
      [...second, ...first, end],
      [...first, first.last, ...second, end],
      [...first, 'PNF_VIDEO 2 0 0 x', end],
      [...first, second.first, second.first, ...second.skip(1), end],
      [
        ...videoTraceLines(1, jsonEncode({...trace, 'fixture': 1})),
        ...second,
        end,
      ],
      [
        ...videoTraceLines(1, jsonEncode({...trace, 'complete': null})),
        ...second,
        end,
      ],
      ['PNF_VIDEO 1 0 1 abcd?', 'PNF_VIDEO_DONE 1'],
    ]) {
      expect(() => decodeVideoTrace(lines), throwsFormatException);
    }
  });
}
