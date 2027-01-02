import 'dart:convert';
import 'dart:io';

import 'package:pilinarafuture/observability/report.dart' show FrameStats;

/// Validates the paired benchmark conditions before comparing any timings.
/// Accepts a JSON array from the harness or a filtered Android log.
typedef Row = Map<String, dynamic>;
typedef Key = (String, bool);

const _measures = ['mean', 'p50', 'p95', 'p99', 'max'];

void _validateTiming(Key key, Row frames, int count) {
  if (frames.containsKey('overBudgetByHz')) {
    final counts = frames['overBudgetByHz'];
    if (counts is! Row || counts.length != FrameStats.referenceHz.length) {
      throw FormatException('Incomplete refresh budgets for $key');
    }
    var previous = 0;
    for (final rate in FrameStats.referenceHz) {
      final current = counts['$rate'];
      if (current is! int || current < previous || current > count) {
        throw FormatException('Invalid $rate Hz count for $key');
      }
      previous = current;
    }
  }
  if (!frames.containsKey('intervalUs')) return;
  final intervals = frames['intervalUs'];
  if (intervals is! Row ||
      intervals['count'] is! int ||
      (intervals['count'] as int) <= 0 ||
      (intervals['count'] as int) >= count) {
    throw FormatException('Invalid interval count for $key');
  }
  for (final name in _measures) {
    final value = intervals[name];
    if (value is! num || !value.isFinite || value <= 0) {
      throw FormatException('Invalid interval $name for $key');
    }
  }
  final p95 = intervals['p95'] as num;
  final p99 = intervals['p99'] as num;
  final max = intervals['max'] as num;
  if ((intervals['p50'] as num) > p95 ||
      p95 > p99 ||
      p99 > max ||
      (intervals['mean'] as num) > max) {
    throw FormatException('Inconsistent vsync intervals for $key');
  }
}

Map<Key, List<Row>> readResults(String path) {
  final text = File(path).readAsStringSync().trim();
  final rows = text.startsWith('[')
      ? (jsonDecode(text) as List).cast<Row>()
      : [
          for (final line in const LineSplitter().convert(text))
            if (line.contains('PNF_SCROLL '))
              jsonDecode(line.split('PNF_SCROLL ').last) as Row,
        ];
  if (!text.startsWith('[')) {
    final ends = RegExp(r'PNF_DONE ([0-9]+)').allMatches(text);
    if (ends.length != 1 ||
        int.parse(ends.single[1]!) != rows.length ||
        text.contains('PNF_FAILURE')) {
      throw const FormatException('Incomplete profile log');
    }
  }
  if (rows.isEmpty) throw const FormatException('No profile samples');
  final grouped = <Key, List<Row>>{};
  for (final row in rows) {
    final key = (row['scene'] as String, row['capture'] as bool);
    final frames = row['frames'] as Row;
    if ((row['pass'] as int) <= 0 ||
        row['profile'] != true ||
        (frames['count'] as int) <= 0 ||
        (row['lost'] ?? 0) != 0) {
      throw FormatException('Invalid or incomplete profile for $key');
    }
    final count = frames['count'] as int;
    final over = frames['overBudget'] as int;
    if (over < 0 || over > count) {
      throw FormatException('Invalid misses for $key');
    }
    if ((row['fixture'] ?? 1) == 2) {
      final breakdown = [
        for (final k in ['uiOnly', 'rasterOnly', 'both']) frames[k],
      ];
      if (breakdown.any((v) => v is! int || v < 0) ||
          breakdown.cast<int>().reduce((a, b) => a + b) != over) {
        throw FormatException('Invalid frame breakdown for $key');
      }
    }
    _validateTiming(key, frames, count);
    final group = grouped.putIfAbsent(key, () => []);
    if (group.isNotEmpty &&
        (group.first['frames'] as Row).containsKey('overBudgetByHz') !=
            frames.containsKey('overBudgetByHz')) {
      throw FormatException('Mixed refresh budget coverage for $key');
    }
    if (group.any((r) => r['pass'] == row['pass'])) {
      throw FormatException('Duplicate pass for $key');
    }
    group.add(row);
  }
  return grouped;
}

String _condition(Row r) => jsonEncode([
  r['system'],
  r['dpr'],
  r['viewport'],
  r['distance'],
  r['frames']['hz'],
  r['estimatedHz'],
  r['fixture'] ?? 1,
  // The original baseline shipped these models and displayed the AI
  // action and badge on retained comments.
  if (r['scene'] == 'comments' || r['scene'] == 'commentThreads')
    r['reviewModels'] ?? 'v1.3.0',
]);

num _median(Iterable<num> values) {
  final data = values.toList()..sort();
  if (data.length.isOdd) return data[data.length ~/ 2];
  return (data[data.length ~/ 2 - 1] + data[data.length ~/ 2]) / 2;
}

Row summarize(List<Row> rows) {
  int sum(String field) =>
      rows.fold(0, (n, row) => n + (row['frames'][field] as int));
  final intervals = [
    for (final row in rows)
      if (row['frames']['intervalUs'] case final Row interval) interval,
  ];
  final count = sum('count');
  final over = sum('overBudget');
  return {
    'runs': rows.length,
    'count': count,
    'overBudget': over,
    'overPercent': 100 * over / count,
    if (rows.first['fixture'] == 2)
      for (final k in ['uiOnly', 'rasterOnly', 'both']) k: sum(k),
    if ((rows.first['frames'] as Row).containsKey('overBudgetByHz'))
      'overBudgetByHz': {
        for (final hz in FrameStats.referenceHz)
          '$hz': rows.fold<int>(
            0,
            (n, r) => n + (r['frames']['overBudgetByHz']['$hz'] as int),
          ),
      },
    // Gaps in the engine callback and initial frames have no interval.
    // Count only passes that actually observed a consecutive pair.
    if (intervals.isNotEmpty)
      'intervalUs': {
        'runs': intervals.length,
        'count': intervals.fold<int>(0, (n, r) => n + (r['count'] as int)),
        for (final k in _measures)
          k: _median(intervals.map((r) => r[k] as num)),
      },
    'medianPassUs': _median(rows.map((r) => r['durationUs'] as int)),
    for (final stage in ['buildUs', 'rasterUs', 'totalUs'])
      stage: {
        for (final statistic in _measures)
          statistic: _median(
            rows.map((r) => r['frames'][stage][statistic] as num),
          ),
      },
    'afterDisposeRss': [for (final row in rows) row['afterDisposeRss']],
  };
}

List<Row> compare(Map<Key, List<Row>> before, Map<Key, List<Row>> after) {
  if (before.keys.toSet().difference(after.keys.toSet()).isNotEmpty ||
      after.keys.toSet().difference(before.keys.toSet()).isNotEmpty) {
    throw const FormatException('Scenario lists differ');
  }
  return [
    for (final key in before.keys) _pair(key, before[key]!, after[key]!),
  ];
}

Row _pair(Key key, List<Row> before, List<Row> after) {
  final passes = before.map((r) => r['pass']).toSet();
  if (before.length != after.length ||
      after.any((r) => !passes.contains(r['pass'])) ||
      {...before.map(_condition), ...after.map(_condition)}.length != 1) {
    throw FormatException('Mismatched conditions for $key');
  }
  return {
    'scene': key.$1,
    'capture': key.$2,
    'conditions': jsonDecode(_condition(before.first)),
    'before': summarize(before),
    'after': summarize(after),
  };
}

void main(List<String> args) {
  if (args.length != 2) {
    throw const FormatException('Provide before and after results or logs.');
  }
  stdout.writeln(
    const JsonEncoder.withIndent('  ').convert(
      compare(readResults(args.first), readResults(args.last)),
    ),
  );
}
