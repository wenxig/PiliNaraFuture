// Compare the cost of first reading a long recording with two ways of
// handing work to a native isolate. Run as an AOT console program.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/observability/report_job.dart';

import 'recording.dart' show recordingFrames;

enum _Mode { foreground, copy, adaptive }

PerformanceReport _trace(int count, int groups) {
  final random = Random(625);
  final data = recordingFrames(count, groups);
  return PerformanceReport(
    durationUs: count * 8333,
    omittedFrames: 0,
    omittedSpans: 0,
    unreportedFrames: 0,
    estimatedRefreshRates: 0,
    frames: [
      for (final (i, f) in data.indexed)
        FrameSample(
          number: i,
          atUs: i * 8333,
          buildUs: f.ui,
          rasterUs: f.raster,
          totalUs: f.total,
          hz: 120,
          scene: f.scene,
        ),
    ],
    spans: [
      for (var i = 0; i < min(8192, count); i++)
        (
          id: i,
          parent: i.isEven ? null : i - 1,
          operation: i.isEven ? Operation.page : Operation.decode,
          scene: Scene.home,
          startUs: i,
          durationUs: random.nextInt(10000),
          outcome: Outcome.success,
        ),
    ],
  );
}

Future<PerformanceReport> _copy(PerformanceReport report) =>
    Isolate.run(() => report..summarize());

int _consume(PerformanceReport report) {
  final view = report.summarize();
  var sum = view.slowFrames.length + view.slowOperations.length;
  for (final group in [view.frames, ...view.scenes.values]) {
    sum += group.overBudget;
    for (final d in [group.build, group.raster, group.total]) {
      sum += d.mean!.round() + d.percentile(95)!;
    }
  }
  for (final op in view.operations.values) {
    sum += op.duration.mean!.round();
  }
  return sum;
}

Future<Map<String, Object>> _measure(
  int pass,
  int count,
  int groups,
  _Mode mode,
) async {
  final report = _trace(count, groups);
  await Future<void>.delayed(const Duration(milliseconds: 6));
  final watch = Stopwatch();
  var last = 0, gap = 0;
  void tick() {
    final now = watch.elapsedMicroseconds;
    gap = max(gap, now - last);
    last = now;
  }

  // A timer can also be delayed by host scheduling. This is a responsiveness
  // probe on the caller's event loop, not an engine frame timing.
  final timer = Timer.periodic(const Duration(milliseconds: 1), (_) => tick());
  try {
    watch.start();
    final FutureOr<PerformanceReport> job = switch (mode) {
      _Mode.foreground => report,
      _Mode.copy => _copy(report),
      _Mode.adaptive => prepareReport(report),
    };
    final submit = watch.elapsedMicroseconds;
    final ready = job is Future<PerformanceReport> ? await job : job;
    final received = watch.elapsedMicroseconds;
    final checksum = _consume(ready);
    tick();
    return {
      'pass': pass,
      'frames': count,
      'scenes': groups,
      'mode': mode.name,
      'submitUs': submit,
      'availableUs': received,
      'readUs': last - received,
      'totalUs': last,
      'maxGapUs': gap,
      'checksum': checksum,
    };
  } finally {
    timer.cancel();
  }
}

Future<void> main() async {
  const modes = _Mode.values;
  for (var pass = 0; pass <= 15; pass++) {
    for (final count in [6000, 6144, 18000, 36000]) {
      for (final groups in [1, 6]) {
        int? expected;
        for (var i = 0; i < modes.length; i++) {
          final result = await _measure(
            pass,
            count,
            groups,
            modes[(i + pass) % modes.length],
          );
          final checksum = result['checksum']! as int;
          expected ??= checksum;
          if (checksum != expected) throw StateError('Inconsistent report');
          stdout.writeln(jsonEncode(result));
        }
      }
    }
  }
}
