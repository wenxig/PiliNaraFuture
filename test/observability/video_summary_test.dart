import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/observability/report.dart';

import '../../tool/performance/video_soak.dart';
import '../../tool/performance/video_summary.dart';

VideoRow _trace({int frames = 1, bool slow = false, bool legacy = false}) {
  final records = <FrameSample>[];
  VideoRow phase(int count) {
    final rows = [
      for (var i = 0; i < count; i++)
        FrameSample(
          number: records.length + i,
          scene: Scene.video,
          atUs: 20000 * (records.length + i + 1),
          buildUs: slow ? 20000 : 1000,
          rasterUs: 2000,
          totalUs: 24000,
          hz: 60,
          intervalUs: legacy || records.isEmpty && i == 0 ? null : 20000,
        ),
    ];
    records.addAll(rows);
    final timing = FrameStats(rows);
    final stats = timing.toJson();
    if (legacy) {
      stats.removeWhere(
        (k, _) => const {
          'uiOnly',
          'rasterOnly',
          'both',
          'overBudgetByHz',
        }.contains(k),
      );
    }
    return {
      'frames': count,
      'expectedTimings': count,
      'over': timing.overBudget,
      'ids': 1000,
      'minPerPaint': 1000,
      'maxPerPaint': 1000,
      'draws': count * 1000,
      'paintFrames': count,
      'timings': stats,
      'rssMiB': 120,
    };
  }

  final data = {
    'system': 'android',
    'view': [800.0, 1600.0],
    'dpr': 2.0,
    'renderer': 'atlas',
    'hz': 60.0,
    'startMs': 30000,
    'pauseMs': 250,
    'video': 480,
    'pass': 1,
    'complete': true,
    'profile': true,
    'fixture': 2,
    'sample': 'real-1000',
    'expected': 1000,
    'startRss': 12,
    'afterDisposeRss': 14,
    'atlasBytes': 4096,
    'seekErrorMs': 100,
    'seekToPaintUs': 41000,
    'phaseOrder': 'c${'s' * frames}r',
    'phases': {'cold': phase(1), 'steady': phase(frames), 'seek': phase(1)},
    'report': {
      'frames': records,
      'omittedFrames': 0,
      'unreportedFrames': 0,
      'omittedSpans': 0,
      'operations': {
        for (final name in ['mediaOpen', 'firstPicture', 'seek'])
          name: {
            'durationUs': {'count': 1, 'max': 32000},
            'outcomes': {'success': 1},
          },
      },
    },
  };
  return jsonDecode(jsonEncode(data)) as VideoRow;
}

List<VideoRow> _series() => [
  for (var pass = 1; pass <= 3; pass++)
    for (final name
        in pass.isOdd
            ? ['real-1000', 'unique-1000']
            : ['unique-1000', 'real-1000'])
      {
        ..._trace(slow: pass == 2),
        'pass': pass,
        'sample': name,
        'afterDisposeRss': 100 * pass + (name == 'real-1000' ? 1 : 2),
      },
];

void main() {
  test('desktop clip order follows sequence numbers and checks duplicates and gaps', () {
    final dir = Directory.systemTemp.createTempSync('video-pass-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final rows = _series();
    File file(String name) => File.fromUri(dir.uri.resolve(name));
    for (final (i, row) in rows.indexed.toList().reversed) {
      file("atlas-${row['sample']}-000${i + 1}.json")
          .writeAsStringSync(jsonEncode(row));
    }
    expect(readSoak(dir.path), rows);
    final copy = file('another-0003.json')..writeAsStringSync('{}');
    expect(() => readSoak(dir.path), throwsFormatException);
    copy.deleteSync();
    file('atlas-unique-1000-0003.json').deleteSync();
    expect(() => readSoak(dir.path), throwsFormatException);
    final archive = file('clips.json')..writeAsStringSync(jsonEncode(rows));
    expect(readSoak(archive.path), rows);
  });
  test('soak compares whole passes and identifies the last partial block', () {
    final report = summarizeSoak(_series(), passes: 3, blockSize: 2);
    expect(report['clips'], 6);
    expect(report['initialRss'], 12);
    expect(report['finalRss'], 302);
    final blocks = report['blocks'] as List<VideoRow>;
    expect(blocks, hasLength(2));
    expect(blocks.first['throughPass'], 2);
    expect(blocks.first['phases']['cold'], {'frames': 4, 'over': 2});
    expect(blocks.first['afterDisposeRss']['count'], 4);
    expect(blocks.first['afterDisposeRss']['min'], 101);
    expect(blocks.first['afterDisposeRss']['max'], 202);
    expect(blocks.last['fromPass'], 3);
    expect(blocks.last['afterDisposeRss']['count'], 2);
    expect(blocks.last['seekToPaintUs']['p95'], 41000);
  });

  test('settled RSS is paired with the last clip of every block and the final pass', () {
    List<VideoRow> snapshots() => [
      for (final (index, row) in _series().indexed)
        {
          ...row,
          'settleEvery': 2,
          'settleMs': 6000,
          if (index == 3 || index == 5) 'settledRss': 50 + index,
        },
    ];
    final report = summarizeSoak(snapshots(), passes: 3);
    expect(report['checkpoints'], [
      {'pass': 2, 'afterDisposeRss': 201, 'settledRss': 53},
      {'pass': 3, 'afterDisposeRss': 302, 'settledRss': 55},
    ]);
    for (final invalid in [
      snapshots()..last.remove('settledRss'),
      snapshots()..first['settledRss'] = 1,
      snapshots()..last['settledRss'] = -1,
      snapshots()..last['settleMs'] = 100,
      snapshots()..first['settleEvery'] = 4,
      snapshots()..last['settleEvery'] = 1,
      _series()..last['settledRss'] = 42,
    ]) {
      expect(() => summarizeSoak(invalid, passes: 3), throwsFormatException);
    }
  });

  test('soak rejects clipped, reordered, mixed and invalid recordings', () {
    for (final data in [
      _series()..removeLast(),
      _series()..removeRange(4, 6),
      _series()..first['sample'] = 'unique-1000',
      _series()..[2]['sample'] = 'real-1000',
      _series()..[3]['pass'] = 1,
      _series()..last['complete'] = false,
      _series()..last['report']['unreportedFrames'] = 1,
      _series()..first['startRss'] = 0,
      _series()..last['afterDisposeRss'] = -1,
      _series()..last['pauseMs'] = 300,
    ]) {
      expect(() => summarizeSoak(data, passes: 3), throwsFormatException);
    }
    expect(() => summarizeSoak(_series(), passes: 1), throwsFormatException);
    expect(
      () => summarizeSoak(_series(), passes: 3, blockSize: 0),
      throwsFormatException,
    );
  });

  test('pool actual frames across clips and preserve each peak', () {
    final rows = summarizeVideo([
      _trace(legacy: true),
      _trace(frames: 3, slow: true),
    ]);
    final sample = rows['samples']['real-1000'] as VideoRow;
    final steady = sample['phases']['steady'] as VideoRow;
    expect(steady['count'], 4);
    expect(steady['overBudget'], 3);
    expect(steady['uiOnly'], 3);
    expect((steady['buildUs'] as Distribution).mean, 15250);
    expect(sample['perRun'], hasLength(2));
    expect(sample['measures']['seekToPaintUs']['p50'], 41000);
  });

  test('software and hardware settings cannot contaminate the other group', () {
    VideoRow trace(String mode) => {
      ..._trace(),
      'system': 'android',
      'decoding': mode,
    };
    expect(
      summarizeVideo([trace('software')])['conditions']['decoding'],
      'software',
    );
    expect(
      () => summarizeVideo([trace('software'), trace('auto')]),
      throwsFormatException,
    );
    expect(() => summarizeVideo([trace('unknown')]), throwsFormatException);
  });

  test('split a single monotonic seek clock without summing percentiles', () {
    final trace = _trace()
      ..['seekCommandUs'] = 32002
      ..['seekPositionUs'] = 37000;
    final report = summarizeVideo([trace]);
    final row = report['samples']['real-1000']['measures'] as VideoRow;
    expect(row['seekCommandUs']['p50'], 32002);
    expect(row['waitPositionUs']['p50'], 4998);
    expect(row['waitPaintUs']['p50'], 4000);
    expect(row['seekToPaintUs']['p50'], 41000);
    expect(() => summarizeVideo([trace, _trace()]), throwsFormatException);
    for (final (cmd, position) in <(int?, int?)>[
      (100, null),
      (null, 100),
      (-1, 200),
      (300, 100),
      (100, 42000),
    ]) {
      expect(
        () => summarizeVideo([
          {...trace, 'seekCommandUs': cmd, 'seekPositionUs': position},
        ]),
        throwsFormatException,
      );
    }
  });

  test(
    'never trust completion when frame, ID or operation totals disagree',
    () {
      for (final mutate in <void Function(VideoRow)>[
        (r) => r['complete'] = false,
        (r) => r['seekErrorMs'] = -700,
        (r) => r['phaseOrder'] = 'cs',
        (r) => r['phaseOrder'] = 'cs-',
        (r) => r['phaseOrder'] = 'csr?',
        (r) => r['report']['frames'][1]['buildUs'] = 40000,
        (r) => r['report']['frames'][0]['hz'] = 120,
        (r) => r['report']['operations']['seek']['outcomes']['success'] = 0,
        (r) => r['report']['unreportedFrames'] = 1,
        (r) => r['phases']['steady']['minPerPaint'] = 999,
        (r) => r['phases']['cold']['expectedTimings'] = 2,
        (r) => r['phases']['seek']['timings']['uiOnly'] = 1,
        (r) => r['phases']['seek']['timings']['overBudgetByHz']['90'] = 9999,
        (r) => r['phases']['seek']['timings']['intervalUs']['max'] = -1,
      ]) {
        final trace = _trace();
        mutate(trace);
        expect(() => summarizeVideo([trace]), throwsFormatException);
      }
    },
  );

  test(
    'never pool starts, input intervals or displays under different conditions',
    () {
      expect(() => summarizeVideo([]), throwsFormatException);
      for (final changes in [
        {
          'view': [1024, 1536],
        },
        {'system': 'macos'},
        {'leadMs': 3500},
        {'hz': 90},
        {'pauseMs': 1000},
        {'video': 1920},
        {'renderer': 'full'},
        {'decoding': 'software'},
      ]) {
        expect(
          () => summarizeVideo([
            _trace(),
            {..._trace(), ...changes},
          ]),
          throwsFormatException,
        );
      }
    },
  );
}
