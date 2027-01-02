import 'package:pilinarafuture/observability/report.dart';

/// Stages are an explicit allowlist. Omit in-flight work, network outcomes,
/// navigation destinations, account state and absolute timestamps.
const startupStages = {
  Operation.startup,
  Operation.startupStrings,
  Operation.startupMedia,
  Operation.startupDirectory,
  Operation.storage,
  Operation.startupNetwork,
  Operation.startupResources,
  Operation.startupPlatform,
  Operation.startupAccounts,
  Operation.startupArchive,
  Operation.startupTheme,
  Operation.startupRoutes,
  Operation.startupMount,
};

const optionalStartupStages = {
  Operation.startupTheme,
  Operation.startupArchive,
};

Map<String, Object> launchMetrics(
  PerformanceReport trace, {
  required int attachedUs,
  required int rasterSignalUs,
  int? shellFrameUs,
}) {
  if (attachedUs < 0 ||
      rasterSignalUs < attachedUs ||
      shellFrameUs != null && shellFrameUs < rasterSignalUs) {
    throw StateError('Inconsistent launch clock');
  }
  final phases = <Operation, SpanSample>{};
  for (final span in trace.spans) {
    if (!startupStages.contains(span.operation)) continue;
    if (span.outcome != Outcome.success ||
        span.durationUs < 0 ||
        phases.containsKey(span.operation)) {
      throw StateError('Invalid launch stage: ${span.operation.name}');
    }
    phases[span.operation] = span;
  }
  final start = phases[Operation.startup];
  final mount = phases[Operation.startupMount];
  if (start == null ||
      mount == null ||
      trace.omittedSpans != 0 ||
      startupStages.any(
        (op) => !optionalStartupStages.contains(op) && !phases.containsKey(op),
      )) {
    throw StateError('Missing launch timings');
  }
  for (final span in phases.values) {
    if (span == start) continue;
    if (span.parent != start.id ||
        span.startUs < start.startUs ||
        span.startUs + span.durationUs > start.startUs + start.durationUs) {
      throw StateError('Launch stage outside startup');
    }
  }
  FrameSample? frame;
  for (final sample in trace.frames) {
    if (sample.atUs >= mount.startUs &&
        (frame == null || sample.atUs < frame.atUs)) {
      frame = sample;
    }
  }
  return {
    'version': 2,
    'attachedUs': attachedUs,
    'rasterSignalUs': rasterSignalUs,
    'shellFrameUs': ?shellFrameUs,
    'estimatedRefreshRates': trace.estimatedRefreshRates,
    'unreportedFrames': trace.unreportedFrames,
    'omittedFrames': trace.omittedFrames,
    'stagesUs': {
      for (final entry in phases.entries)
        entry.key.name: entry.value.durationUs,
    },
    'offsetsUs': {
      for (final entry in phases.entries)
        entry.key.name: entry.value.startUs - start.startUs,
    },
    if (frame != null)
      'firstMeasured': {
        'uiUs': frame.buildUs,
        'rasterUs': frame.rasterUs,
        'totalUs': frame.totalUs,
        'hz': frame.hz,
      },
  };
}
