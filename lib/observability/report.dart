/// The recording format deliberately has no fields for identifiers, content,
/// arbitrary labels, request URLs, headers, error text or wall-clock timestamps.
enum Scene {
  startup,
  home,
  search,
  video,
  shorts,
  live,
  comments,
  dynamics,
  member,
  settings,
  downloads,
  article,
  other,
}

enum Operation {
  startup,
  storage,
  navigation,
  pointerToFrame,
  page,
  pagination,
  api,
  resource,
  retry,
  grpc,
  playUrl,
  mediaOpen,
  firstPicture,
  buffering,
  seek,
  commentFilter,
  danmakuIndex,
  danmakuLayout,
}

enum Outcome { success, failed, cancelled, incomplete }

typedef SpanSample = ({
  int id,
  int? parent,
  Operation operation,
  Scene scene,
  int startUs,
  int durationUs,
  Outcome outcome,
});

final class FrameSample {
  const FrameSample({
    required this.scene,
    required this.atUs,
    required this.buildUs,
    required this.rasterUs,
    required this.totalUs,
    required this.hz,
  });

  final Scene scene;
  final int atUs;
  final int buildUs;
  final int rasterUs;
  final int totalUs;
  final double hz;

  // UI and raster run in a pipeline. Total latency alone doesn't imply a miss.
  bool get overBudget => buildUs * hz > 1000000 || rasterUs * hz > 1000000;

  Map<String, Object> toJson() => {
    'scene': scene.name,
    'atUs': atUs,
    'buildUs': buildUs,
    'rasterUs': rasterUs,
    'totalUs': totalUs,
    'hz': hz,
  };
}

/// Nearest rank. A missing measurement must never appear as a zero latency.
final class Distribution {
  Distribution(Iterable<int> data) : _values = data.toList()..sort();
  final List<int> _values;
  int get count => _values.length;
  int? percentile(int percent) {
    RangeError.checkValueInInterval(percent, 1, 100, 'percent');
    return count == 0 ? null : _values[(count * percent - 1) ~/ 100];
  }

  Map<String, int?> toJson() => {
    'count': count,
    'p50': percentile(50),
    'p95': percentile(95),
    'p99': percentile(99),
    'max': percentile(100),
  };
}

final class FrameStats {
  FrameStats(List<FrameSample> samples)
    : build = Distribution(samples.map((f) => f.buildUs)),
      raster = Distribution(samples.map((f) => f.rasterUs)),
      total = Distribution(samples.map((f) => f.totalUs)),
      overBudget = samples.where((f) => f.overBudget).length,
      refreshRates = (samples.map((f) => f.hz).toSet().toList()..sort());

  final Distribution build;
  final Distribution raster;
  final Distribution total;
  final int overBudget;
  final List<double> refreshRates;
  int get count => build.count;
  Map<String, Object> toJson() => {
    'count': count,
    'overBudget': overBudget,
    'hz': refreshRates,
    'buildUs': build,
    'rasterUs': raster,
    'totalUs': total,
  };
}

final class OperationStats {
  OperationStats(List<SpanSample> samples)
    : duration = Distribution(
        samples
            .where((e) => e.outcome == Outcome.success)
            .map((e) => e.durationUs),
      ),
      outcomes = {
        for (final outcome in Outcome.values)
          outcome: samples.where((e) => e.outcome == outcome).length,
      };

  final Distribution duration;
  final Map<Outcome, int> outcomes;

  Map<String, Object> toJson() => {
    'durationUs': duration,
    'outcomes': outcomes.map((k, v) => MapEntry(k.name, v)),
  };
}

final class PerformanceReport {
  PerformanceReport({
    required this.durationUs,
    required List<FrameSample> frames,
    required List<SpanSample> spans,
    required this.omittedFrames,
    required this.omittedSpans,
    required this.unreportedFrames,
    required this.estimatedRefreshRates,
  }) : frames = List.unmodifiable(frames),
       spans = List.unmodifiable(spans);

  final int durationUs;
  final List<FrameSample> frames;
  final List<SpanSample> spans;
  final int omittedFrames;
  final int omittedSpans;
  final int unreportedFrames;
  final int estimatedRefreshRates;

  late final frameStats = FrameStats(frames);
  late final scenes = _group(frames, (f) => f.scene, FrameStats.new);
  late final operations = _group(spans, (s) => s.operation, OperationStats.new);

  static Map<K, V> _group<T, K, V>(
    List<T> samples,
    K Function(T) key,
    V Function(List<T>) summary,
  ) {
    final groups = <K, List<T>>{};
    for (final sample in samples) {
      (groups[key(sample)] ??= []).add(sample);
    }
    return groups.map((k, v) => MapEntry(k, summary(v)));
  }

  Map<String, Object> toJson() => {
    'schema': 1,
    'durationUs': durationUs,
    'omittedFrames': omittedFrames,
    'omittedSpans': omittedSpans,
    'unreportedFrames': unreportedFrames,
    'estimatedRefreshRates': estimatedRefreshRates,
    'summary': frameStats,
    'scenes': scenes.map((k, v) => MapEntry(k.name, v)),
    'operations': operations.map((k, v) => MapEntry(k.name, v)),
    'frames': frames,
    'spans': [
      for (final s in spans)
        {
          'id': s.id,
          'parent': s.parent,
          'operation': s.operation.name,
          'scene': s.scene.name,
          'startUs': s.startUs,
          'durationUs': s.durationUs,
          'outcome': s.outcome.name,
        },
    ],
  };
}
