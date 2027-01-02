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
    'frames': <String, dynamic>{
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

  test(
    'reference budgets pool counts while keeping legacy results unknown',
    () {
      final recent = [_run(1), _run(2), _run(3)];
      for (final r in recent) {
        final f = r['frames'] as bench.Row;
        f['overBudgetByHz'] = {'60': 0, '90': r['pass'], '120': 5};
        if (r['pass'] != 2) {
          f['intervalUs'] = {
            ...f['buildUs'] as bench.Row,
            'count': (f['count'] as int) - 1,
          };
        }
      }
      result.writeAsStringSync(jsonEncode([_run(1), _run(2), _run(3)]));
      final legacy = bench.readResults(result.path);
      result.writeAsStringSync(jsonEncode(recent));
      final pair = bench.compare(legacy, bench.readResults(result.path)).single;
      expect(pair['before'], isNot(contains('overBudgetByHz')));
      expect(pair['before'], isNot(contains('intervalUs')));
      expect(pair['after']['overBudgetByHz'], {'60': 0, '90': 6, '120': 15});
      final intervals = pair['after']['intervalUs'];
      expect(intervals['count'], 398);
      expect(intervals['runs'], 2);
      expect(intervals['p95'], 1002);
    },
  );

  test('declines impossible reference counts and incomplete timings', () {
    final first = _run(1);
    final f = first['frames'] as bench.Row;
    void rejected([bench.Row? extra]) {
      result.writeAsStringSync(jsonEncode([first, ?extra]));
      expect(() => bench.readResults(result.path), throwsFormatException);
    }

    for (final v in [
      null,
      {'60': 0, '90': 1},
      {'60': 1, '90': 0, '120': 1},
      {'60': 0, '90': 1, '120': 101},
      {'60': 0, '90': 1, '120': -1},
      {'60': 0, '90': 1, '120': 2.5},
    ]) {
      f['overBudgetByHz'] = v;
      rejected();
    }
    f['overBudgetByHz'] = {'60': 1, '90': 1, '120': 1};
    rejected(_run(2));
    final valid = {...f['buildUs'] as bench.Row, 'count': 99};
    for (final v in [
      null,
      {'count': 45},
      {...valid, 'count': 100},
      {...valid, 'p50': 0},
      {...valid, 'mean': 5001},
      {...valid, 'p95': 2500},
    ]) {
      f['intervalUs'] = v;
      rejected();
    }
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

  test('the original fixture cannot be compared to isolated avatars', () {
    for (final scene in ['comments', 'commentThreads']) {
      final original = _run(1)..['scene'] = scene;
      final local = {
        ...original,
        'fixture': 2,
        'frames': {
          ...original['frames'] as bench.Row,
          'uiOnly': 0,
          'rasterOnly': 1,
          'both': 0,
        },
      };
      final key = (scene, true);
      expect(
        () => bench.compare(
          {
            key: [original],
          },
          {
            key: [local],
          },
        ),
        throwsFormatException,
      );
      expect(
        () => bench.compare(
          {
            key: [local],
          },
          {
            key: [
              {...local, 'reviewModels': 'absent'},
            ],
          },
        ),
        throwsFormatException,
      );
      expect(
        bench.compare(
          {
            key: [local],
          },
          {
            key: [local],
          },
        ),
        hasLength(1),
      );
    }
  });

  test('rejects truncated logs and invalid per-stage totals', () {
    final row = _run(1)..['fixture'] = 2;
    final frames = (row['frames'] as bench.Row)
      ..addAll({'uiOnly': 0, 'rasterOnly': 1, 'both': 0});
    void write(String end) => result.writeAsStringSync(
      'I/flutter: PNF_SCROLL ${jsonEncode(row)}\n$end',
    );
    for (final end in ['', 'PNF_DONE 2', 'PNF_FAILURE x\nPNF_DONE 1']) {
      write(end);
      expect(() => bench.readResults(result.path), throwsFormatException);
    }
    write('PNF_DONE 1');
    final parsed = bench.readResults(result.path);
    expect(bench.compare(parsed, parsed).single['after']['rasterOnly'], 1);
    for (final v in [-1, 1, null]) {
      frames['both'] = v;
      write('PNF_DONE 1');
      expect(() => bench.readResults(result.path), throwsFormatException);
    }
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
        key: [
          _run(1)..['viewport'] = [360, 600],
        ],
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
