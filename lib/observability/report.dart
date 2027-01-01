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
  fontLoad,
  accountChange,
  navigation,
  pointerToFrame,
  page,
  pagination,
  recommendationApp,
  recommendationWeb,
  recommendationDesktop,
  recommendationMerge,
  pullRefresh,
  api,
  decode,
  resource,
  downloadPrepare,
  downloadTransfer,
  imageExport,
  downloadCommit,
  downloadScan,
  retry,
  requestQueue,
  sharedRead,
  grpc,
  videoDetails,
  playUrl,
  mediaSource,
  mediaWait,
  mediaReopen,
  fullscreen,
  displayMode,
  cdnProbe,
  mediaOpen,
  firstPicture,
  buffering,
  seek,
  seekPreview,
  subtitle,
  chatParts,
  chatResponse,
  chatFirstDelta,
  liveConnect,
  liveReconnect,
  liveMessages,
  liveChat,
  commentTree,
  commentFilter,
  commentQueue,
  commentSender,
  commentText,
  commentUsername,
  commentImage,
  commentImageLoad,
  commentImageModel,
  modelDownload,
  modelVerify,
  modelValidate,
  searchFilter,
  imageUpload,
  messageSend,
  videoUpload,
  videoSubmission,
  replyArchive,
  replyVisibility,
  frameCapture,
  imageEncode,
  archiveRead,
  archiveWrite,
  archiveExport,
  danmakuIndex,
  danmakuLayout,
  danmakuShape,
  danmakuPacking,
  danmakuTexture,
  danmakuMerge,
  danmakuRestore,
  maskIndex,
  maskSegment,
  maskDecode,
  maskOutline,
  webpEncode,
}

enum CacheKind {
  replyReview,
  replyAvatar,
  danmakuSegment,
  maskSegment,
  recommendationBatch,
  searchPreview,
}

enum CacheAccess { hit, shared, miss }

/// Counts are per logical lookup, not per request attempt. A shared lookup waits
/// for work in progress. Only a hit has a completed value ready immediately.
final class CacheStats {
  CacheStats(Map<CacheAccess, int> counts)
    : hits = counts[CacheAccess.hit] ?? 0,
      shared = counts[CacheAccess.shared] ?? 0,
      misses = counts[CacheAccess.miss] ?? 0;

  final int hits, shared, misses;
  int get total => hits + shared + misses;

  Map<String, int> toJson() => {
    'hits': hits,
    'shared': shared,
    'misses': misses,
  };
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

/// Counts track explicit lifetimes, not OS handles, native bytes or object GC.
enum ResourceKind { playback, liveChat, read }

final class ResourceActivity {
  const ResourceActivity({
    required this.initial,
    required this.opened,
    required this.released,
  });
  final int initial, opened, released;
  int get remaining => initial + opened - released;
  bool get empty => initial == 0 && opened == 0 && released == 0;
  Map<String, int> toJson() => {
    'initial': initial,
    'opened': opened,
    'released': released,
    'remaining': remaining,
  };
}

final class ResourceSample {
  const ResourceSample({
    required this.atUs,
    required this.scene,
    required this.residentBytes,
    required this.imageBytes,
    required this.pendingImages,
    required this.liveImages,
  });

  final int atUs;
  final Scene scene;
  final int? residentBytes;
  final int imageBytes;
  final int pendingImages;
  final int liveImages;

  Map<String, Object> toJson() => {
    'atUs': atUs,
    'scene': scene.name,
    'residentBytes': ?residentBytes,
    'imageBytes': imageBytes,
    'pendingImages': pendingImages,
    'liveImages': liveImages,
  };
}

final class FrameSample {
  const FrameSample({
    required this.number,
    required this.scene,
    required this.atUs,
    required this.buildUs,
    required this.rasterUs,
    required this.totalUs,
    required this.hz,
  });

  // Only for joining local profiler samples. Not part of the export.
  final int number;
  final Scene scene;
  final int atUs;
  final int buildUs;
  final int rasterUs;
  final int totalUs;
  final double hz;

  // UI and raster run in a pipeline. Total latency alone doesn't imply a miss.
  double get budgetRatio =>
      (buildUs > rasterUs ? buildUs : rasterUs) * hz / 1000000;
  bool get buildOverBudget => buildUs * hz > Duration.microsecondsPerSecond;
  bool get rasterOverBudget => rasterUs * hz > Duration.microsecondsPerSecond;
  bool get overBudget => buildOverBudget || rasterOverBudget;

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

  double? get mean =>
      count == 0 ? null : _values.reduce((a, b) => a + b) / count;

  Map<String, num?> toJson() => {
    'count': count,
    'mean': mean,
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
      misses = _misses(samples),
      refreshRates = (samples.map((f) => f.hz).toSet().toList()..sort());

  // Three exclusive buckets. Compute once at export/view time, with each
  // frame's own refresh rate, without recording another stream of events.
  static ({int ui, int raster, int both}) _misses(List<FrameSample> samples) {
    var ui = 0, raster = 0, both = 0;
    for (final sample in samples) {
      switch ((sample.buildOverBudget, sample.rasterOverBudget)) {
        case (true, false):
          ui++;
        case (false, true):
          raster++;
        case (true, true):
          both++;
        case (false, false):
          break;
      }
    }
    return (ui: ui, raster: raster, both: both);
  }

  final Distribution build;
  final Distribution raster;
  final Distribution total;
  final ({int ui, int raster, int both}) misses;
  int get overBudget => misses.ui + misses.raster + misses.both;
  final List<double> refreshRates;
  int get count => build.count;
  Map<String, Object> toJson() => {
    'count': count,
    'overBudget': overBudget,
    'uiOnly': misses.ui,
    'rasterOnly': misses.raster,
    'both': misses.both,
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
    Map<CacheKind, CacheStats> caches = const {},
    List<ResourceSample> resources = const [],
    Map<ResourceKind, ResourceActivity> activity = const {},
    required this.omittedFrames,
    required this.omittedSpans,
    required this.unreportedFrames,
    required this.estimatedRefreshRates,
  }) : frames = List.unmodifiable(frames),
       caches = Map.unmodifiable(caches),
       resources = List.unmodifiable(resources),
       activity = Map.unmodifiable(activity),
       spans = List.unmodifiable(spans);

  final int durationUs;
  final List<FrameSample> frames;
  final List<SpanSample> spans;
  final Map<CacheKind, CacheStats> caches;
  final List<ResourceSample> resources;
  final Map<ResourceKind, ResourceActivity> activity;
  final int omittedFrames;
  final int omittedSpans;
  final int unreportedFrames;
  final int estimatedRefreshRates;

  late final frameStats = FrameStats(frames);
  late final slowFrames = _slowest(
    frames.where((f) => f.overBudget),
    (f) => f.budgetRatio,
  );
  late final slowOperations = _slowest(
    spans.where((s) => s.outcome == Outcome.success),
    (s) => s.durationUs,
  );

  // Keep the five most expensive samples without sorting or copying a trace.
  static List<T> _slowest<T>(Iterable<T> samples, num Function(T) score) {
    final top = <T>[];
    for (final sample in samples) {
      final value = score(sample);
      if (top.length == 5 && score(top.last) >= value) continue;
      var index = top.length;
      while (index > 0 && score(top[index - 1]) < value) {
        index--;
      }
      top.insert(index, sample);
      if (top.length > 5) top.removeLast();
    }
    return List.unmodifiable(top);
  }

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
    if (caches.isNotEmpty) 'caches': caches.map((k, v) => MapEntry(k.name, v)),
    if (activity.isNotEmpty)
      'activity': activity.map((k, v) => MapEntry(k.name, v)),
    'resources': resources,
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
