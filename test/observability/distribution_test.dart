import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/observability/report.dart';

PerformanceReport _report(
  List<FrameSample> frames, [
  List<SpanSample> spans = const [],
]) => PerformanceReport(
  durationUs: 300000000,
  frames: frames,
  spans: spans,
  omittedFrames: 0,
  omittedSpans: 0,
  unreportedFrames: 0,
  estimatedRefreshRates: 0,
);

void main() {
  test('all nearest ranks preserve short, long and repeated durations', () {
    final random = Random(454);
    const edge = [
      0,
      255,
      256,
      257,
      32768,
      65534,
      65535,
      65536,
      65537,
      300000000,
    ];
    for (final n in [0, 1, 511, 512, 513, 10000, 36000]) {
      for (final values in [
        List.generate(
          n,
          (i) => i % 31 == 0 ? edge[i % edge.length] : random.nextInt(65536),
        ),
        List.generate(n, (i) => edge[i % edge.length]),
        List.generate(n, (i) => i == n - 1 ? -1 : 65535),
        List.generate(n, (i) => 300000000 - i),
      ]) {
        final sorted = values.toList()..sort();
        final immutable = List<int>.unmodifiable(values);
        final sample = Distribution(immutable);
        final lazy = Distribution(values.reversed.where((_) => true));
        for (final dist in [sample, lazy]) {
          expect(dist.count, n);
          expect(
            dist.mean,
            n == 0 ? null : sorted.fold<int>(0, (total, v) => total + v) / n,
          );
          final ranks = [for (var p = 1; p <= 100; p++) dist.percentile(p)];
          expect(ranks, [
            for (var p = 1; p <= 100; p++)
              n == 0 ? null : sorted[(n * p / 100).ceil() - 1],
          ]);
        }
        expect(immutable, values);
        values.clear();
        expect(sample.percentile(100), n == 0 ? null : sorted.last);
      }
    }
  });

  test(
    'one scene shares immutable frame statistics and ties keep capture order',
    () {
      final frames = [
        for (var i = 0; i < 600; i++)
          FrameSample(
            number: i,
            scene: .video,
            atUs: i,
            buildUs: 20000,
            rasterUs: 4000,
            totalUs: 70000,
            hz: 60,
          ),
      ];
      final report = _report(frames);
      expect(report.scenes[Scene.video], same(report.frameStats));
      expect(report.frameStats.misses, (ui: 600, raster: 0, both: 0));
      expect(report.frameStats.total.percentile(99), 70000);
      expect(report.slowFrames.map((f) => f.number), [0, 1, 2, 3, 4]);
      expect(
        () => report.frameStats.refreshRates.clear(),
        throwsUnsupportedError,
      );
      expect(_report([]).scenes, isEmpty);
    },
  );

  test('changing refresh rates use exclusive buckets per scene and frame', () {
    final report = _report([
      for (var i = 0; i < 1800; i++)
        FrameSample(
          number: i,
          scene: i.isEven ? .home : .video,
          atUs: i,
          buildUs: 11000,
          rasterUs: i.isEven ? 13000 : 4000,
          totalUs: 20000,
          hz: const [60.0, 90.0, 120.0][i % 3],
        ),
    ]);
    expect(report.frameStats.misses, (ui: 300, raster: 300, both: 300));
    expect(report.frameStats.refreshRates, [60, 90, 120]);
    expect(report.scenes[Scene.home]!.misses, (ui: 0, raster: 300, both: 300));
    expect(report.scenes[Scene.video]!.misses, (ui: 300, raster: 0, both: 0));
    expect(report.slowFrames.map((f) => f.number), [2, 8, 14, 20, 26]);
  });

  test('failed or cancelled spans count but never skew successful latency', () {
    final report = _report([], [
      for (var i = 0; i < 8192; i++)
        (
          id: i,
          parent: i.isOdd ? i - 1 : null,
          operation: Operation.decode,
          scene: Scene.home,
          startUs: i,
          durationUs: i % 4 == 0 ? i : 300000000,
          outcome: Outcome.values[i % 4],
        ),
    ]);
    final decode = report.operations[Operation.decode]!;
    expect(decode.outcomes, {
      for (final outcome in Outcome.values) outcome: 2048,
    });
    expect(decode.duration.count, 2048);
    expect(decode.duration.percentile(100), 8188);
    expect(report.slowOperations.map((s) => s.id), [
      8188,
      8184,
      8180,
      8176,
      8172,
    ]);
  });
}
