// Standalone AOT measurement of the recording API, nested spans, statistics
// and encoding. Synthetic timings do not include rendering, engine callbacks,
// isolate transfer or writing the exported file.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/report.dart';

typedef RecordingFrame = ({int ui, int raster, int total, Scene scene});

List<RecordingFrame> recordingFrames(int count, int groups) {
  final random = Random(454);
  return [
    for (var i = 0; i < count; i++)
      (
        ui: random.nextInt(15400) + 500,
        raster: random.nextInt(21000) + 500,
        total: random.nextInt(39000) + 22000,
        scene: Scene.values[i * groups ~/ count],
      ),
  ];
}

Map<String, int> _measure(List<RecordingFrame> values) {
  final watch = Stopwatch();
  final recorder = Recording();
  watch.start();
  for (var first = 0; first < values.length; first += 30) {
    final end = min(first + 30, values.length);
    for (var i = first; i < end; i++) {
      recorder.submitted(i, values[i].scene, 120);
    }
    for (var i = first; i < end; i++) {
      final v = values[i];
      recorder.rendered(i, v.ui, v.raster, v.total);
    }
  }
  watch.stop();
  final frames = watch.elapsedMicroseconds;
  final spans = min(8192, values.length);
  watch
    ..reset()
    ..start();
  for (var i = 0; i < spans; i += 2) {
    recorder.begin(.page, .home)!
      ..run(() => recorder.begin(.decode, .home)!.end())
      ..end();
  }
  watch.stop();
  final events = watch.elapsedMicroseconds;
  watch
    ..reset()
    ..start();
  final report = recorder.report();
  watch.stop();
  final snapshot = watch.elapsedMicroseconds;
  if (report.omittedFrames != 0 ||
      report.unreportedFrames != 0 ||
      report.omittedSpans != 0 ||
      report.spans.length != spans ||
      report.frames.length != values.length) {
    throw StateError('Incomplete trace');
  }
  watch
    ..reset()
    ..start();
  final overall = report.frameStats;
  final worst = report.slowFrames;
  final spansByOperation = report.operations;
  final grouped = report.scenes;
  final slow = report.slowOperations;
  var checksum = 0;
  for (final stats in [overall, ...grouped.values]) {
    checksum += stats.overBudget;
    for (final distribution in [stats.build, stats.raster, stats.total]) {
      checksum += distribution.mean!.round();
      checksum += distribution.percentile(95)!;
    }
  }
  watch.stop();
  final summary = watch.elapsedMicroseconds;
  if (spansByOperation.length != 2 ||
      slow.length != 5 ||
      worst.length != 5 ||
      grouped.values.fold<int>(0, (n, g) => n + g.count) != overall.count) {
    throw StateError('Invalid summary');
  }
  watch
    ..reset()
    ..start();
  final bytes = utf8.encode(jsonEncode(report));
  watch.stop();
  return {
    'frames': values.length,
    'spans': spans,
    'scenes': grouped.length,
    'recordUs': frames,
    'eventsUs': events,
    'snapshotUs': snapshot,
    'summaryUs': summary,
    'jsonUs': watch.elapsedMicroseconds,
    'jsonBytes': bytes.length,
    'checksum': checksum,
  };
}

void main() {
  final sets = [
    for (final frames in [1800, 18000, 36000])
      for (final groups in [1, 6]) recordingFrames(frames, groups),
  ];
  // Pass zero warms the runtime. Reverse the order on alternate passes.
  for (var i = 0; i < 10; i++) {
    for (final input in i.isEven ? sets : sets.reversed) {
      stdout.writeln(jsonEncode({'pass': i, ..._measure(input)}));
    }
  }
}
