// Recompute phase statistics from the sanitized trace, including for the
// historical renderer with the replay-video adapter. Never trust a partially
// recorded stress case or silently pool runs from different conditions.
import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';

import 'package:pilinarafuture/observability/report.dart';

import 'video_log.dart';

typedef VideoRow = Map<String, dynamic>;
const _stages = {'p': 'preload', 'c': 'cold', 's': 'steady', 'r': 'seek'};

List<VideoRow> readVideoSet(String file) {
  final bytes = File(file).readAsBytesSync();
  final text = utf8
      .decode(file.endsWith('.gz') ? gzip.decode(bytes) : bytes)
      .trim();
  if (text.startsWith('[')) return (jsonDecode(text) as List).cast<VideoRow>();
  if (text.startsWith('{')) return [jsonDecode(text) as VideoRow];
  return decodeVideoTrace(const LineSplitter().convert(text));
}

void _require(bool ok, String field) {
  if (!ok) throw FormatException('Invalid video recording ($field)');
}

FrameSample _frame(int index, VideoRow f) {
  _require(f['scene'] == 'video', 'scene');
  return FrameSample(
    number: index,
    scene: Scene.video,
    atUs: f['atUs'] as int,
    buildUs: f['buildUs'] as int,
    rasterUs: f['rasterUs'] as int,
    totalUs: f['totalUs'] as int,
    hz: (f['hz'] as num).toDouble(),
    intervalUs: f['intervalUs'] as int?,
  );
}

VideoRow _condition(VideoRow row) => {
  for (final field in [
    'system',
    'renderer',
    'view',
    'hz',
    'dpr',
    'video',
    'startMs',
    'pauseMs',
  ])
    field: row[field],
  'leadMs': row['leadMs'] ?? 0,
  if (row.containsKey('settleEvery')) 'settleEvery': row['settleEvery'],
  if (row.containsKey('settleMs')) 'settleMs': row['settleMs'],
  if (row.containsKey('decoding')) 'decoding': row['decoding'],
  if (row.containsKey('seekCommandUs') || row.containsKey('seekPositionUs'))
    'seekStages': true,
};

/// Summaries pool frames only inside one sample under identical conditions.
/// Per-run maxima are retained separately, in input order.
final class _Group {
  _Group(this.count);
  final int count;
  final _samples = <String, List<FrameSample>>{};
  final _runs = <VideoRow>[];

  void add(VideoRow row) {
    final trace = row['report'] as VideoRow;
    final labels = row['phaseOrder'] as String;
    final frames = (trace['frames'] as List).cast<VideoRow>();
    _require(
      row['complete'] == true &&
          row['profile'] == true &&
          (!row.containsKey('decoding') ||
              row['system'] == 'android' &&
                  const {'auto', 'software'}.contains(row['decoding'])) &&
          row['fixture'] == 2 &&
          row['expected'] == count &&
          count >= 1000 &&
          row['sample'].toString().endsWith('-$count') &&
          (row['video'] as int) > 0 &&
          (row['hz'] as num) > 0 &&
          (row['seekErrorMs'] as int).abs() < 700 &&
          (row['seekToPaintUs'] as int) > 0 &&
          labels.length == frames.length &&
          trace['omittedSpans'] == 0 &&
          trace['omittedFrames'] == 0 &&
          trace['unreportedFrames'] == 0,
      'coverage',
    );
    final byPhase = <String, List<FrameSample>>{};
    for (final (i, data) in frames.indexed) {
      final code = labels[i];
      if (code == '-') continue;
      _require(_stages.containsKey(code), 'phase');
      final frame = _frame(i, data);
      _require(
        frame.hz == row['hz'] &&
            frame.buildUs >= 0 &&
            frame.rasterUs >= 0 &&
            frame.totalUs >= 0,
        'frame',
      );
      (byPhase[_stages[code]!] ??= []).add(frame);
    }
    final stages = {
      if ((row['leadMs'] ?? 0) != 0) 'preload': row['preload'] as VideoRow,
      ...(row['phases'] as VideoRow).cast<String, VideoRow>(),
    };
    _require(
      stages.keys.toSet().containsAll(['cold', 'steady', 'seek']) &&
          stages.length == byPhase.length,
      'phases',
    );
    final peaks = <VideoRow>[];
    for (final entry in stages.entries) {
      final phase = entry.key;
      final data = entry.value;
      final samples = byPhase[phase] ?? const <FrameSample>[];
      _require(
        samples.isNotEmpty &&
            samples.length == data['expectedTimings'] &&
            samples.length == data['frames'],
        '$phase frames',
      );
      if (phase != 'preload') {
        _require(
          data['ids'] == count &&
              data['minPerPaint'] == count &&
              data['maxPerPaint'] == count &&
              (data['paintFrames'] as int) > 0 &&
              (data['paintFrames'] as int) <= samples.length &&
              (data['draws'] as int) >= count * (data['paintFrames'] as int),
          '$phase IDs',
        );
      }
      final stats = FrameStats(samples);
      final recorded = data['timings'] as VideoRow;
      final computed = jsonDecode(jsonEncode(stats)) as VideoRow;
      _require(
        stats.overBudget == data['over'] &&
            [
              'count',
              'hz',
              'overBudget',
              if (recorded.containsKey('overBudgetByHz')) 'overBudgetByHz',
              if (recorded.containsKey('intervalUs')) 'intervalUs',
              'buildUs',
              'rasterUs',
              'totalUs',
              if (recorded.containsKey('both')) ...[
                'uiOnly',
                'rasterOnly',
                'both',
              ],
            ].every(
              (key) => const DeepCollectionEquality().equals(
                computed[key],
                recorded[key],
              ),
            ),
        '$phase timings',
      );
      peaks.add({
        'phase': phase,
        'frames': samples.length,
        'over': stats.overBudget,
        'paintFrames': data['paintFrames'],
        'rssMiB': data['rssMiB'],
        'maxBuildUs': stats.build.percentile(100),
        'maxRasterUs': stats.raster.percentile(100),
      });
      (_samples[phase] ??= []).addAll(samples);
    }
    int duration(String key) {
      final entry = (trace['operations'] as VideoRow)[key] as VideoRow;
      final times = entry['durationUs'] as VideoRow;
      _require(times['count'] == 1 && entry['outcomes']['success'] == 1, key);
      return times['max'] as int;
    }

    final command = row['seekCommandUs'];
    final position = row['seekPositionUs'];
    final paint = row['seekToPaintUs'] as int;
    final seek = duration('seek');
    if (row.containsKey('seekCommandUs') || row.containsKey('seekPositionUs')) {
      _require(
        command is int &&
            position is int &&
            command >= 0 &&
            command <= position &&
            position <= paint,
        'seek clock',
      );
    }
    _runs.add({
      'pass': row['pass'],
      'mediaOpenUs': duration('mediaOpen'),
      'firstPictureUs': duration('firstPicture'),
      'seekUs': seek,
      if (command is int && position is int) ...{
        'seekCommandUs': command,
        'waitPositionUs': position - command,
        'waitPaintUs': paint - position,
      },
      for (final k in [
        'seekToPaintUs',
        'seekErrorMs',
        'startRss',
        'afterDisposeRss',
        'atlasBytes',
      ])
        k: row[k],
      'peaks': peaks,
    });
  }

  VideoRow summarize() => {
    'runs': _runs.length,
    'expected': count,
    'phases': {
      for (final entry in _samples.entries)
        entry.key: FrameStats(entry.value).toJson(),
    },
    'measures': {
      for (final field in [
        'mediaOpenUs',
        'firstPictureUs',
        'seekUs',
        if (_runs.first.containsKey('seekCommandUs')) ...[
          'seekCommandUs',
          'waitPositionUs',
          'waitPaintUs',
        ],
        'seekToPaintUs',
        'startRss',
        'afterDisposeRss',
        'atlasBytes',
      ])
        field: Distribution(_runs.map((r) => r[field] as int)).toJson(),
    },
    'perRun': _runs,
  };
}

VideoRow summarizeVideo(List<VideoRow> records) {
  _require(records.isNotEmpty, 'empty');
  final conditions = _condition(records.first);
  final groups = <String, _Group>{};
  for (final row in records) {
    _require(
      const DeepCollectionEquality().equals(conditions, _condition(row)),
      'mixed conditions',
    );
    groups
        .putIfAbsent(
          row['sample'] as String,
          () => _Group(row['expected'] as int),
        )
        .add(row);
  }
  return {
    'conditions': conditions,
    'samples': groups.map((k, g) => MapEntry(k, g.summarize())),
  };
}

void main(List<String> args) {
  final inputs = args
      .map((name) => File(name).absolute.uri.normalizePath())
      .toSet();
  _require(inputs.length == args.length, 'duplicate input');
  final records = args.expand(readVideoSet).toList();
  stdout.writeln(jsonEncode(summarizeVideo(records)));
}
