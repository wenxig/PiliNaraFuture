import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/observability/export.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/observability/report_job.dart';

PerformanceReport _large() => PerformanceReport(
  durationUs: 300000000,
  frames: [
    for (var i = 0; i < 36000; i++)
      FrameSample(
        number: (1 << 43) + i,
        scene: Scene.values[i % Scene.values.length],
        atUs: i * 8333,
        intervalUs: i % 4 == 0 ? null : 8333 + i,
        buildUs: (i + 1) * 89,
        rasterUs: i * 79,
        totalUs: i * 98 + 50,
        hz: [60.0000038, 90.0, 120.0][i % 3],
      ),
  ],
  spans: [
    for (var i = 0; i < 8192; i++)
      (
        id: i,
        parent: i.isEven ? null : i - 1,
        operation: Operation.values[i % Operation.values.length],
        scene: Scene.values[(i + 7) % Scene.values.length],
        startUs: i * 56,
        durationUs: (i + 1) * 108,
        outcome: Outcome.values[i % Outcome.values.length],
      ),
  ],
  caches: {
    CacheKind.values.first: CacheStats({
      CacheAccess.hit: 10,
      CacheAccess.shared: 1,
      CacheAccess.miss: 4,
    }),
  },
  resources: const [
    ResourceSample(
      atUs: 999,
      scene: Scene.settings,
      residentBytes: 1 << 35,
      imageBytes: 721,
      pendingImages: 11,
      liveImages: 23,
    ),
  ],
  activity: const {
    ResourceKind.playback: ResourceActivity(
      initial: 3,
      opened: 8,
      released: 10,
    ),
  },
  omittedFrames: 5,
  omittedSpans: 6,
  unreportedFrames: 7,
  estimatedRefreshRates: 8,
);

void main() {
  test(
    'a complete large capture survives both worker transfers exactly',
    () async {
      final source = _large();
      final result = prepareReport(source);
      expect(result, isA<Future<PerformanceReport>>());
      final ready = await result;
      final expected = jsonEncode(source);
      expect(jsonEncode(ready) == expected, isTrue);
      for (var i = 0; i < source.frames.length; i++) {
        if (ready.frames[i].number != source.frames[i].number) {
          fail('Frame number changed at $i');
        }
      }
      expect(
        ready.slowFrames.map((f) => f.number),
        source.slowFrames.map((f) => f.number),
      );
      expect(ready.slowOperations, source.slowOperations);
      expect(ready.spans[0].parent, isNull);
      expect(ready.spans[1].parent, 0);
      final json = await runReportJob(ready, encodeReport);
      final data =
          (jsonDecode(utf8.decode(json)) as Map).cast<String, Object?>()
            ..remove('platform')
            ..remove('build');
      expect(jsonEncode(data) == expected, isTrue);
      expect(jsonEncode(ready) == expected, isTrue);
    },
  );

  testWidgets('a small report remains immediately available', (tester) async {
    final monitor = PerformanceMonitor()..start();
    addTearDown(monitor.dispose);
    monitor.begin(.decode)!.end();
    final finish = monitor.stop();
    expect(monitor.finishing, isFalse);
    expect(monitor.report!.spans.single.operation, Operation.decode);
    await finish;
  });

  testWidgets('late worker cannot replace a restarted capture', (tester) async {
    final gate = Completer<PerformanceReport>();
    final requests = <PerformanceReport>[];
    final monitor = PerformanceMonitor(
      prepare: (report) {
        requests.add(report);
        return requests.length == 1 ? gate.future : report;
      },
    );
    addTearDown(monitor.dispose);
    monitor.start();
    monitor.begin(.page)!.end();
    final first = monitor.stop();
    expect(monitor.finishing, isTrue);
    expect(monitor.recording, isFalse);
    expect(monitor.report, isNull);
    expect(monitor.stop(), same(first));
    monitor.start();
    expect(monitor.recording, isFalse);
    monitor
      ..clear()
      ..start();
    await first;
    monitor.begin(.decode)!.end();
    await monitor.stop();
    expect(monitor.report, same(requests.last));
    expect(monitor.report!.spans.single.operation, Operation.decode);
    gate.complete(requests.first);
    await tester.pump();
    expect(monitor.report, same(requests.last));
    expect(monitor.finishing, isFalse);
  });

  testWidgets('a failed worker falls back to the original recording', (
    tester,
  ) async {
    for (final pending in [false, true]) {
      final monitor = PerformanceMonitor(
        prepare: (report) {
          final failure = StateError('worker unavailable');
          if (pending) return Future<PerformanceReport>.error(failure);
          throw failure;
        },
      )..start();
      addTearDown(monitor.dispose);
      monitor.begin(.decode)!.end();
      await monitor.stop();
      expect(monitor.finishing, isFalse);
      expect(monitor.report!.spans.single.outcome, Outcome.success);
      expect(jsonEncode(monitor.report), isNot(contains('worker unavailable')));
    }
  });

  testWidgets(
    'dispose finishes the pending stop and prevents later notifications',
    (tester) async {
      final gate = Completer<PerformanceReport>();
      late PerformanceReport snapshot;
      final monitor = PerformanceMonitor(
        prepare: (report) {
          snapshot = report;
          return gate.future;
        },
      )..start();
      var notifications = 0;
      monitor.addListener(() => notifications++);
      final stop = monitor.stop();
      expect(notifications, 1);
      monitor.dispose();
      await stop;
      gate.complete(snapshot);
      await tester.pump();
      expect(notifications, 1);
      expect(monitor.report, isNull);
    },
  );
}
