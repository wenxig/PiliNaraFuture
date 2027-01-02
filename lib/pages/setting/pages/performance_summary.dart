import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/report.dart';

String milliseconds(int? us) =>
    us == null ? '—' : '${(us / 1000).toStringAsFixed(2)} ms';

String _seconds(int us) => '${(us / 1000000).toStringAsFixed(2)} s';
String _mb(int bytes) => '${(bytes / 1048576).toStringAsFixed(1)} MiB';

extension FrameSummary on FrameStats {
  String get ratio => '${(overBudget * 100 / count).toStringAsFixed(1)}%';
  String get breakdown => tr('performance.frameCauses', [
    misses.ui,
    misses.raster,
    misses.both,
  ]);
  String get reference => tr('performance.reference', [
    referenceMisses.entries
        .map((entry) => '${entry.key} Hz · ${entry.value}')
        .join('   /   '),
  ]);
  String get description {
    if (count == 0) return tr('performance.noFrames');
    String hz(double value) => '${value.toStringAsFixed(1)} Hz';
    return tr('performance.missed', [
      overBudget,
      count,
      ratio,
      refreshRates.length == 1
          ? hz(refreshRates.first)
          : '${hz(refreshRates.first)} – ${hz(refreshRates.last)}',
    ]);
  }

  Iterable<(String, Distribution)> get stages sync* {
    yield (tr('performance.ui'), build);
    yield (tr('performance.raster'), raster);
    yield (tr('performance.total'), total);
    if (intervals.count > 0) yield (tr('performance.interval'), intervals);
  }
}

extension OperationSummary on OperationStats {
  String get counts => tr('performance.counts', [
    for (final outcome in Outcome.values) outcomes[outcome],
  ]);
}

extension PerformanceSummary on PerformanceReport {
  String? get lossNote {
    final lost = unreportedFrames + omittedFrames;
    if (lost + omittedSpans + estimatedRefreshRates == 0) return null;
    return tr('performance.partial', [
      lost,
      omittedSpans,
      estimatedRefreshRates,
    ]);
  }

  Iterable<String> get cacheLines sync* {
    for (final MapEntry(key: kind, value: stats) in caches.entries) {
      final ratio = stats.total == 0
          ? '—'
          : '${(stats.hits * 100 / stats.total).toStringAsFixed(1)}%';
      yield tr('performance.cacheLine', [
        tr('performance.cache.${kind.name}'),
        ratio,
        stats.hits,
        stats.shared,
        stats.misses,
      ]);
    }
  }

  Iterable<String> get activityLines sync* {
    for (final MapEntry(key: kind, value: counts) in activity.entries) {
      yield tr('performance.activityLine', [
        tr('performance.resource.${kind.name}'),
        counts.initial,
        counts.opened,
        counts.released,
        counts.remaining,
      ]);
    }
    if (activity.isNotEmpty) yield tr('performance.activityHelp');
  }

  Iterable<String> get resourceLines sync* {
    if (resources.isEmpty) return;
    final resident = resources.map((s) => s.residentBytes).whereType<int>();
    String line(String label, Iterable<int> bytes) =>
        tr('performance.memoryLine', [
          label,
          _mb(bytes.first),
          _mb(bytes.reduce((a, b) => a > b ? a : b)),
          _mb(bytes.last),
        ]);
    if (resident.isNotEmpty) yield line(tr('performance.resident'), resident);
    yield line(
      tr('performance.imageCache'),
      resources.map((s) => s.imageBytes),
    );
  }

  Iterable<String> get frameLines => slowFrames.map(
    (f) =>
        '${_seconds(f.atUs)} · ${tr('performance.scene.${f.scene.name}')} · '
        '${f.hz.toStringAsFixed(1)} Hz\n'
        '${tr('performance.ui')} ${milliseconds(f.buildUs)} · '
        '${tr('performance.raster')} ${milliseconds(f.rasterUs)}',
  );

  Iterable<String> get operationLines => slowOperations.map(
    (s) =>
        '${_seconds(s.startUs)} · ${tr('performance.scene.${s.scene.name}')} · '
        '${tr('performance.op.${s.operation.name}')} · ${milliseconds(s.durationUs)}',
  );

  String get readable {
    String distribution(Distribution data) => [
      for (final p in [50, 95, 99]) 'P$p ${milliseconds(data.percentile(p))}',
      '${tr('performance.maximum')} ${milliseconds(data.percentile(100))}',
    ].join(' · ');
    Iterable<String> explain(FrameStats data) sync* {
      yield data.description;
      if (data.count == 0) return;
      if (data.overBudget > 0) yield data.breakdown;
      yield data.reference;
      for (final (label, values) in data.stages) {
        yield '$label   ${distribution(values)}';
      }
    }

    return [
      'PiliNaraFuture · ${tr('settings.open.performance')} · ${_seconds(durationUs)}',
      '',
      tr('performance.frames'),
      ...explain(frameStats),
      tr('performance.budgetHelp'),
      ?lossNote,
      ...resourceLines,
      if (activity.isNotEmpty) ...[
        '',
        tr('performance.activity'),
        ...activityLines,
      ],
      if (caches.isNotEmpty) ...[
        '',
        tr('performance.caches'),
        ...cacheLines,
      ],
      for (final entry in scenes.entries) ...[
        '',
        tr('performance.scene.${entry.key.name}'),
        ...explain(entry.value),
      ],
      if (slowFrames.isNotEmpty) ...[
        '',
        tr('performance.slowFrames'),
        ...frameLines,
      ],
      if (operations.isNotEmpty) ...[
        '',
        tr('performance.operations'),
        tr('performance.operationHelp'),
        for (final entry in operations.entries) ...[
          '',
          tr('performance.op.${entry.key.name}'),
          entry.value.counts,
          if (entry.value.duration.count > 0)
            distribution(entry.value.duration),
        ],
      ],
      if (slowOperations.isNotEmpty) ...[
        '',
        tr('performance.slowOperations'),
        ...operationLines,
      ],
    ].join('\n');
  }
}
