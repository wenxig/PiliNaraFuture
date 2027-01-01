import 'dart:convert';
import 'dart:io';

/// Validates the paired benchmark conditions before comparing any timings.
/// Accepts a JSON array from the harness or a filtered Android log.
typedef Row = Map<String, dynamic>;
typedef Key = (String, bool);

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
    final group = grouped.putIfAbsent(key, () => []);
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
  final count = sum('count');
  final over = sum('overBudget');
  return {
    'runs': rows.length,
    'count': count,
    'overBudget': over,
    'overPercent': 100 * over / count,
    if (rows.first['fixture'] == 2)
      for (final k in ['uiOnly', 'rasterOnly', 'both']) k: sum(k),
    'medianPassUs': _median(rows.map((r) => r['durationUs'] as int)),
    for (final stage in ['buildUs', 'rasterUs', 'totalUs'])
      stage: {
        for (final statistic in ['mean', 'p50', 'p95', 'p99', 'max'])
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
