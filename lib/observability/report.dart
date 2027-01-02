import 'dart:typed_data';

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
  startupStrings,
  startupMedia,
  startupDirectory,
  startupNetwork,
  startupResources,
  startupPlatform,
  startupAccounts,
  startupArchive,
  startupTheme,
  startupRoutes,
  startupMount,
  browserSetup,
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
  mediaRestoreVideo,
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
  modelRestore,
  modelCheck,
  modelInstall,
  modelReuse,
  modelActivate,
  modelRemove,
}

enum CacheKind {
  replyReview,
  replyAvatar,
  danmakuSegment,
  maskSegment,
  recommendationBatch,
  searchPreview,
  reviewFile,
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

/// Relative timing between consecutive Flutter frames in one scene.
/// Never export an engine clock reading. A missing sample breaks the chain.
final class FrameCadence {
  int? _number, _vsyncUs;
  Scene? _scene;

  int? advance(int number, Scene scene, int? vsyncUs) {
    final prior = _vsyncUs;
    final consecutive = _number == number - 1 && scene == _scene;
    _number = number;
    _scene = scene;
    _vsyncUs = vsyncUs;
    if (!consecutive || prior == null || vsyncUs == null || vsyncUs <= prior) {
      return null;
    }
    return vsyncUs - prior;
  }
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
    this.intervalUs,
  });

  // Only for joining local profiler samples. Not part of the export.
  final int number;
  final Scene scene;
  final int atUs;
  final int buildUs;
  final int rasterUs;
  final int totalUs;
  final double hz;
  final int? intervalUs;

  // UI and raster run in a pipeline. Total latency alone doesn't imply a miss.
  int get slowestUs => buildUs > rasterUs ? buildUs : rasterUs;
  double get budgetRatio => slowestUs * hz / Duration.microsecondsPerSecond;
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
    'intervalUs': ?intervalUs,
  };
}

/// Nearest rank. A missing measurement must never appear as a zero latency.
final class Distribution {
  Distribution(Iterable<int> data) : this._take(data.toList(growable: false));

  // Only for lists owned exclusively by this report.
  Distribution._take(List<int> data) : _values = _sort(data);

  /// Most frame intervals fit in two bytes. Count both digits in one pass,
  /// then stably distribute by the low byte and the high byte. Keep the
  /// original microseconds for every long frame and operation.
  static List<int> _sort(List<int> values) {
    if (values.length < 512) return values..sort();
    final counts = Uint32List(512);
    final outliers = <int>[];
    for (final value in values) {
      if (value < 0) return values..sort();
      if (value >= 65536) {
        if (outliers.length >= values.length ~/ 4) return values..sort();
        outliers.add(value);
        continue;
      }
      ++counts[value & 255];
      ++counts[256 + (value >> 8)];
    }
    var lo = 0, hi = 0;
    for (var i = 0; i < 256; i++) {
      final lowCount = counts[i];
      final highCount = counts[i + 256];
      counts[i] = lo;
      counts[i + 256] = hi;
      lo += lowCount;
      hi += highCount;
    }
    final scratch = Uint16List(lo);
    for (final value in values) {
      if (value < 65536) scratch[counts[value & 255]++] = value;
    }
    for (final value in scratch) {
      values[counts[256 + (value >> 8)]++] = value;
    }
    if (outliers.isNotEmpty) {
      values.setRange(lo, values.length, outliers..sort());
    }
    return values;
  }

  final List<int> _values;
  int get count => _values.length;
  int? percentile(int percent) {
    RangeError.checkValueInInterval(percent, 1, 100, 'percent');
    return count == 0 ? null : _values[(count * percent - 1) ~/ 100];
  }

  late final double? mean = count == 0 ? null : _sum() / count;
  int _sum() {
    var total = 0;
    for (final value in _values) {
      total += value;
    }
    return total;
  }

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
  FrameStats._(
    this.build,
    this.raster,
    this.total,
    this.misses,
    this.refreshRates,
    this.intervals,
    this.referenceMisses,
  );

  factory FrameStats(List<FrameSample> samples) {
    final count = samples.length;
    final build = List<int>.filled(count, 0);
    final raster = List<int>.filled(count, 0);
    final total = List<int>.filled(count, 0);
    final intervals = <int>[];
    final reference = List<int>.filled(referenceHz.length, 0);
    final rates = <double>{};
    double? previous;
    // Each frame belongs to at most one bucket at its own refresh rate.
    var ui = 0, rasterOnly = 0, both = 0;
    for (var i = 0; i < count; i++) {
      final sample = samples[i];
      build[i] = sample.buildUs;
      raster[i] = sample.rasterUs;
      total[i] = sample.totalUs;
      if (sample.intervalUs case final interval?) intervals.add(interval);
      final slowest = sample.slowestUs;
      // The reference rates are sorted. A short frame is on time at all
      // lower rates. Keep these separate from the per-frame engine budget.
      for (var j = referenceHz.length - 1; j >= 0; j--) {
        if (slowest * referenceHz[j] <= Duration.microsecondsPerSecond) break;
        reference[j]++;
      }
      if (sample.hz != previous) {
        rates.add(sample.hz);
        previous = sample.hz;
      }
      switch ((sample.buildOverBudget, sample.rasterOverBudget)) {
        case (true, false):
          ui++;
        case (false, true):
          rasterOnly++;
        case (true, true):
          both++;
        case (false, false):
          break;
      }
    }
    return FrameStats._(
      Distribution._take(build),
      Distribution._take(raster),
      Distribution._take(total),
      (ui: ui, raster: rasterOnly, both: both),
      List.unmodifiable(rates.toList()..sort()),
      Distribution._take(intervals),
      Map.unmodifiable(Map.fromIterables(referenceHz, reference)),
    );
  }

  final Distribution build;
  final Distribution raster;
  final Distribution total;
  final ({int ui, int raster, int both}) misses;
  int get overBudget => misses.ui + misses.raster + misses.both;
  final List<double> refreshRates;
  final Distribution intervals;
  static const referenceHz = [60, 90, 120];
  final Map<int, int> referenceMisses;
  int get count => build.count;
  Map<String, Object> toJson() => {
    'count': count,
    'overBudget': overBudget,
    'uiOnly': misses.ui,
    'rasterOnly': misses.raster,
    'both': misses.both,
    'hz': refreshRates,
    'overBudgetByHz': referenceMisses.map(
      (hz, value) => MapEntry('$hz', value),
    ),
    if (intervals.count > 0) 'intervalUs': intervals,
    'buildUs': build,
    'rasterUs': raster,
    'totalUs': total,
  };
}

final class OperationStats {
  OperationStats._(this.duration, this.outcomes);

  factory OperationStats(List<SpanSample> samples) {
    final totals = List<int>.filled(Outcome.values.length, 0);
    final successes = <int>[];
    for (final sample in samples) {
      totals[sample.outcome.index]++;
      if (sample.outcome == Outcome.success) successes.add(sample.durationUs);
    }
    return OperationStats._(
      Distribution._take(successes),
      {for (final outcome in Outcome.values) outcome: totals[outcome.index]},
    );
  }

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

  /// Preserve the recording context when moving just its high-volume tables.
  PerformanceReport withSamples({
    required List<FrameSample> frames,
    required List<SpanSample> spans,
  }) => PerformanceReport(
    durationUs: durationUs,
    frames: frames,
    spans: spans,
    caches: caches,
    resources: resources,
    activity: activity,
    omittedFrames: omittedFrames,
    omittedSpans: omittedSpans,
    unreportedFrames: unreportedFrames,
    estimatedRefreshRates: estimatedRefreshRates,
  );

  /// Resolve all the lazy collections needed by the first settings frame.
  /// A native worker can do this before handing the result back to the UI.
  ({
    FrameStats frames,
    Map<Scene, FrameStats> scenes,
    Map<Operation, OperationStats> operations,
    List<FrameSample> slowFrames,
    List<SpanSample> slowOperations,
  })
  summarize() => (
    frames: frameStats,
    scenes: scenes,
    operations: operations,
    slowFrames: slowFrames,
    slowOperations: slowOperations,
  );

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
    num? cutoff;
    for (final sample in samples) {
      final value = score(sample);
      if (cutoff != null && cutoff >= value) continue;
      var index = top.length;
      while (index > 0 && score(top[index - 1]) < value) {
        index--;
      }
      top.insert(index, sample);
      if (top.length > 5) top.removeLast();
      if (top.length == 5) cutoff = score(top.last);
    }
    return List.unmodifiable(top);
  }

  late final scenes =
      frames.isNotEmpty && frames.every((f) => f.scene == frames.first.scene)
      ? {frames.first.scene: frameStats}
      : _group(frames, (f) => f.scene, FrameStats.new);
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
