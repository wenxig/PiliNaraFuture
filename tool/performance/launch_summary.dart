import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:pilinarafuture/observability/report.dart';

import 'launch_metrics.dart';

typedef _Row = Map<String, Object?>;

void main(List<String> args) {
  if (args.length != 1) {
    throw ArgumentError('Expected an Android launch JSON file');
  }
  final data = jsonDecode(File(args.single).readAsStringSync());
  if (data is! List) {
    throw const FormatException('Expected an array of process starts');
  }
  stdout.writeln(jsonEncode(launchSummary(data)));
}

/// One install followed by cold process restarts with a warm disk cache.
/// Only aggregate the restarts. Accept the original system-only numbers too.
Map<String, Object?> launchSummary(List<Object?> inputs) {
  if (inputs.length < 2) throw const FormatException('Missing restart');
  final rows = <Map<String, int>>[];
  for (final input in inputs) {
    final row = switch (input) {
      int ms when ms > 0 => {'androidLaunchMs': ms},
      final _Row sample => _metrics(sample),
      _ => throw const FormatException('Invalid launch record'),
    };
    if (rows.isNotEmpty &&
        (rows.first.length != row.length ||
            !rows.first.keys.every(row.containsKey))) {
      throw const FormatException('Launch records from different conditions');
    }
    rows.add(row);
  }
  return {
    'first': rows.first,
    'restarts': {
      for (final key in rows.first.keys)
        key: Distribution(rows.skip(1).map((r) => r[key]!)).toJson(),
    },
  };
}

int _number(_Row row, String name) {
  final value = row[name];
  if (value is! int || value < 0) {
    throw const FormatException('Invalid launch time or count');
  }
  return value;
}

Map<String, int> _metrics(_Row sample) {
  final ms = _number(sample, 'androidLaunchMs');
  if (ms == 0) throw const FormatException('Missing Activity timing');
  final result = {'androidLaunchMs': ms};
  if (sample.length == 1) return result;
  final version = _number(sample, 'version');
  if (version != 1 && version != 2) {
    throw const FormatException('Unknown launch version');
  }
  for (final key in [
    'attachedUs',
    'rasterSignalUs',
    'estimatedRefreshRates',
    'unreportedFrames',
    'omittedFrames',
    if (version >= 2 && sample.containsKey('shellFrameUs')) 'shellFrameUs',
  ]) {
    result[key] = _number(sample, key);
  }
  if (result['rasterSignalUs']! < result['attachedUs']! ||
      (result['shellFrameUs'] ?? result['rasterSignalUs']!) <
          result['rasterSignalUs']!) {
    throw const FormatException('Launch markers out of order');
  }
  if (sample['firstMeasured'] case final _Row first) {
    for (final key in ['uiUs', 'rasterUs', 'totalUs']) {
      result['first.$key'] = _number(first, key);
    }
  }
  final phases = sample['stagesUs'];
  if (phases is! _Row) throw const FormatException('Missing stages');
  for (final stage in startupStages) {
    if (optionalStartupStages.contains(stage) &&
        !phases.containsKey(stage.name)) {
      continue;
    }
    result['${stage.name}Us'] = _number(phases, stage.name);
  }
  if (version == 2) {
    final offsets = sample['offsetsUs'];
    if (offsets is! _Row || _number(offsets, 'startup') != 0) {
      throw const FormatException('Invalid launch origin');
    }
    final intervals = <(int, int)>[];
    for (final stage in startupStages) {
      if (stage == Operation.startup || !phases.containsKey(stage.name)) {
        continue;
      }
      final start = _number(offsets, stage.name);
      final end = start + _number(phases, stage.name);
      if (end > result['startupUs']!) {
        throw const FormatException('Stage exceeds startup');
      }
      intervals.add((start, end));
    }
    intervals.sort((a, b) => a.$1.compareTo(b.$1));
    // Sum how much child work is already covered by another interval.
    // This is elapsed overlap, not an estimate of time saved or CPU work.
    var overlap = 0, latest = 0;
    for (final (start, end) in intervals) {
      if (start < latest) overlap += math.min(end, latest) - start;
      latest = math.max(latest, end);
    }
    result['overlapUs'] = overlap;
  }
  return result;
}
