import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/performance/compare.dart' as bench;

bench.Row _run(int round, {int over = 1, double hz = 60.0}) {
  final timing = {
    'mean': 1000,
    'p50': 500,
    'p95': 1000 + round,
    'p99': 2000,
    'max': 4000,
  };
  return {
    'pass': round,
    'scene': 'home',
    'capture': true,
    'profile': true,
    'system': 'android',
    'dpr': 2,
    'viewport': [390, 600],
    'distance': 12000,
    'durationUs': 3200000,
    'afterDisposeRss': 10,
    'lost': 0,
    'frames': {
      'count': round * 100,
      'overBudget': over,
      'hz': [hz],
      'buildUs': timing,
      'rasterUs': timing,
      'totalUs': timing,
    },
  };
}

void main() {
  late Directory dir;
  late File result;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('pili_compare_');
    result = File('${dir.path}/measurements.log');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('pairs logcat and array data, pools counts and takes the median of per-pass timings', () {
    result.writeAsStringSync(jsonEncode([_run(1), _run(2), _run(3)]));
    final before = bench.readResults(result.path);
    result.writeAsStringSync(
      [
        for (final pass in [1, 2, 3])
          'I/flutter (12345): PNF_SCROLL ${jsonEncode(_run(pass, over: pass))}',
        'I/flutter (12345): PNF_DONE 3',
      ].join('\n'),
    );
    final pair = bench.compare(before, bench.readResults(result.path)).single;
    expect(pair['before']['buildUs']['p95'], 1002);
    expect(pair['before']['overPercent'], .5);
    expect(pair['after']['overPercent'], 1);
  });

  test('original comment runs require the same installed review models', () {
    final first = _run(1)..['scene'] = 'comments';
    final before = {
      ('comments', true): [first],
    };
    final after = {...first, 'reviewModels': 'absent'};
    final runs = {
      ('comments', true): [after],
    };
    expect(() => bench.compare(before, runs), throwsFormatException);
    after['reviewModels'] = 'v1.3.0';
    expect(bench.compare(before, runs), hasLength(1));
  });

  test('missing, lost, duplicate or unmatched samples cannot pass', () {
    for (final rows in [
      <Object?>[],
      [_run(0)],
      [_run(1)..['lost'] = 1],
      [_run(1), _run(1)],
      [_run(1)..['profile'] = false],
    ]) {
      result.writeAsStringSync(jsonEncode(rows));
      expect(() => bench.readResults(result.path), throwsFormatException);
    }
    const key = ('home', true);
    final before = {
      key: [_run(1)],
    };
    expect(() => bench.compare(before, {}), throwsFormatException);
    expect(
      () => bench.compare(before, {
        key: [_run(2)],
      }),
      throwsFormatException,
    );
    expect(
      () => bench.compare(before, {
        key: [_run(1, hz: 120)],
      }),
      throwsFormatException,
    );
  });
}
