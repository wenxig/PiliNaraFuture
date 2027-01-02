import 'dart:async';
import 'dart:convert';
import 'dart:ui' show Display, PlatformDispatcher;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/observability/recording.dart';

class _Displays extends Fake implements PlatformDispatcher {
  _Displays(this.displays);

  @override
  final List<Display> displays;
}

class _Display extends Fake implements Display {
  @override
  double get refreshRate => 90;
}

void main() {
  test(
    'fixed budgets share the exact same frames and ignore pipeline span',
    () {
      final r = Recording();
      final work = [8333, 8334, 11111, 11112, 16666, 16667];
      for (final (index, us) in work.indexed) {
        r
          ..submitted(index, Scene.home, 90)
          ..rendered(index, index.isOdd ? 100 : us, us, us * 3);
      }
      final stats = r.report().frameStats;
      expect(stats.overBudget, 3);
      expect(stats.referenceMisses, {60: 1, 90: 3, 120: 5});
      expect(stats.toJson()['overBudgetByHz'], {'60': 1, '90': 3, '120': 5});
      expect(stats.intervals.count, 0);
      expect(stats.toJson().containsKey('intervalUs'), isFalse);
    },
  );

  test('record cadence without exporting clock readings or bridging gaps', () {
    const base = 99887766001234;
    final r = Recording();
    for (final i in [1, 2, 3, 4, 6, 7, 8, 9, 10, 11]) {
      r.submitted(i, i <= 2 ? Scene.home : Scene.video, 120);
    }
    r
      ..rendered(1, 1, 1, 3, vsyncUs: base)
      ..rendered(2, 1, 1, 3, vsyncUs: base + 11111)
      ..rendered(3, 1, 1, 3, vsyncUs: base + 22222)
      ..rendered(4, 1, 1, 3, vsyncUs: base + 33333)
      ..rendered(6, 1, 1, 3, vsyncUs: base + 55555)
      ..rendered(7, 1, 1, 3)
      ..rendered(8, 1, 1, 3, vsyncUs: base + 77777)
      ..rendered(9, 1, 1, 3, vsyncUs: base + 77776)
      ..rendered(10, 1, 1, 3, vsyncUs: base + 77776)
      ..rendered(11, 1, 1, 3, vsyncUs: base + 1077776);
    final report = r.report();
    expect(report.frames.map((f) => f.intervalUs), [
      null,
      11111,
      null,
      11111,
      null,
      null,
      null,
      null,
      null,
      1000000,
    ]);
    expect(report.frameStats.intervals.percentile(50), 11111);
    expect(report.scenes[Scene.home]!.intervals.count, 1);
    expect(report.scenes[Scene.video]!.intervals.count, 2);
    expect(report.frameStats.intervals.percentile(95), 1000000);
    expect(jsonEncode(report), isNot(contains('99887766')));
  });
  test('the desktop warm-up frame may have no display or view metrics', () {
    final dispatcher = _Displays([]);
    expect(displayRefreshRate(dispatcher), 0);
    dispatcher.displays.add(_Display());
    expect(displayRefreshRate(dispatcher), 90);
  });

  test(
    'nearest rank and separate per-frame budgets at changing refresh rates',
    () {
      final r = Recording()
        ..submitted(12, Scene.home, 60)
        ..submitted(13, Scene.video, 120)
        ..submitted(14, Scene.video, 90)
        ..rendered(11, 99999, 99999, 99999)
        ..rendered(12, 15000, 15000, 31000)
        ..rendered(13, 8334, 2000, 11000)
        ..rendered(13, 9000, 2000, 11000)
        ..rendered(14, 2000, 11112, 14000);
      final report = r.report();
      expect(report.frameStats.overBudget, 2);
      expect(report.frameStats.misses, (ui: 1, raster: 1, both: 0));
      expect(report.frameStats.count, 3);
      expect(report.frameStats.build.percentile(50), 8334);
      expect(report.scenes[Scene.home]!.overBudget, 0);
      expect(report.scenes[Scene.video]!.overBudget, 2);
      expect(report.frameStats.total.percentile(99), 31000);
      expect(Distribution([]).percentile(99), isNull);
      expect(Distribution(List.generate(100, (i) => i + 1)).percentile(95), 95);
      expect(() => Distribution([1]).percentile(0), throwsRangeError);
    },
  );

  test('simultaneous overruns count once, budget equality is on time', () {
    final report =
        (Recording()
              ..submitted(1, Scene.comments, 100)
              ..submitted(2, Scene.comments, 100)
              ..submitted(3, Scene.comments, 60)
              ..rendered(1, 10000, 10000, 21000)
              ..rendered(2, 10001, 10001, 23000)
              ..rendered(3, 10001, 10001, 23000))
            .report();
    final frames = report.scenes[Scene.comments]!;
    expect(frames.misses, (ui: 0, raster: 0, both: 1));
    expect(frames.overBudget, 1);
    expect(FrameStats([]).misses, (ui: 0, raster: 0, both: 0));
  });

  test('cache counts stay bounded and independent of span capacity', () {
    final capture = Recording(maxSpans: 0);
    for (var i = 0; i < 10000; i++) {
      capture.recordCache(.replyAvatar, .hit);
    }
    capture
      ..recordCache(.replyAvatar, .shared)
      ..recordCache(.danmakuSegment, .miss)
      ..stop()
      ..recordCache(.replyAvatar, .hit);
    final report = capture.report();
    expect(report.spans, isEmpty);
    expect(report.omittedSpans, 0);
    expect(report.caches[CacheKind.replyAvatar]!.total, 10001);
    expect(jsonDecode(jsonEncode(report))['caches'], {
      'replyAvatar': {'hits': 10000, 'shared': 1, 'misses': 0},
      'danmakuSegment': {'hits': 0, 'shared': 0, 'misses': 1},
    });
    expect(report.caches.clear, throwsUnsupportedError);
    expect(Recording().report().toJson().containsKey('caches'), isFalse);
  });
  test('ending a recording drains only previously submitted frames', () {
    var now = 0;
    final r = Recording(nowUs: () => now, maxFrames: 2, maxSpans: 1);
    final span = r.begin(Operation.page, Scene.comments)!;
    r
      ..submitted(1, Scene.comments, double.nan)
      ..submitted(2, Scene.comments, 90)
      ..submitted(3, Scene.comments, 120);
    expect(r.begin(Operation.page, Scene.home), isNull);
    now = 100;
    r.stop();
    now = 300;
    span.end();
    r
      ..submitted(4, Scene.home, 120)
      ..rendered(4, 2000, 5000, 8000)
      ..rendered(1, 2000, 5000, 8000);
    final report = r.report();
    expect(report.durationUs, 100);
    expect(report.frames.single.scene, Scene.comments);
    expect(report.frames.single.hz, 60);
    expect(report.estimatedRefreshRates, 1);
    expect(report.unreportedFrames, 1);
    expect(report.omittedFrames, 1);
    expect(report.omittedSpans, 1);
    expect(report.spans.single.outcome, Outcome.incomplete);
    expect(report.spans.single.durationUs, 100);
    expect(report.operations[Operation.page]!.duration.count, 0);
    r.rendered(2, 1, 2, 3);
    expect(report.frames, hasLength(1));
  });

  test(
    'parallel traces retain lineage and never capture errors or payloads',
    () async {
      final r = Recording();
      const secret = 'https://example.test/?token=PRIVATE';
      final gate = Completer<void>();
      final first = r.measure(Operation.page, Scene.video, () async {
        await gate.future;
        return r.measure(Operation.api, Scene.video, () async => secret);
      });
      final error = StateError(secret);
      await expectLater(
        r.measure(Operation.page, Scene.search, () {
          return r.measure(
            Operation.api,
            Scene.search,
            () async => throw error,
          );
        }),
        throwsA(same(error)),
      );
      gate.complete();
      expect(await first, secret);
      final report = r.report();
      expect(report.spans.map((s) => s.parent), [null, null, 1, 0]);
      expect(report.operations[Operation.api]!.outcomes[Outcome.failed], 1);
      expect(report.operations[Operation.api]!.duration.count, 1);
      expect(jsonEncode(report), isNot(contains('PRIVATE')));
    },
  );

  test(
    'cancellation marks a normal return and preserves the original error',
    () async {
      final r = Recording();
      final error = StateError('cancelled transfer');
      expect(
        await r.measure(
          Operation.api,
          Scene.comments,
          () async => 42,
          cancelled: () => true,
        ),
        42,
      );
      await expectLater(
        r.measure(
          Operation.api,
          Scene.comments,
          () async => throw error,
          cancelled: () => true,
        ),
        throwsA(same(error)),
      );
      expect(r.report().spans.map((s) => s.outcome), [
        Outcome.cancelled,
        Outcome.cancelled,
      ]);
    },
  );

  testWidgets('disabled monitoring is passive and stopping is idempotent', (
    tester,
  ) async {
    final monitor = PerformanceMonitor();
    addTearDown(monitor.dispose);
    final future = Future.value(42);
    expect(monitor.measure(Operation.page, () => future), same(future));
    expect(monitor.begin(Operation.page), isNull);
    monitor
      ..start()
      ..start();
    await tester.pumpWidget(const SizedBox.expand());
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    final stop = monitor.stop();
    if (monitor.finishing) expect(monitor.stop(), same(stop));
    await tester.pump(const Duration(seconds: 2));
    await stop;
    expect(monitor.report, isNotNull);
    monitor.clear();
    expect(monitor.report, isNull);
    expect(monitor.recording, isFalse);
  });

  testWidgets('clear and restart ignore queued callbacks and stale spans', (
    tester,
  ) async {
    final monitor = PerformanceMonitor(limit: const Duration(seconds: 1));
    addTearDown(monitor.dispose);
    monitor.start();
    final stale = monitor.begin(Operation.api)!;
    await tester.pump();
    final old = monitor.stop();
    monitor
      ..clear()
      ..start();
    await old;
    stale.end();
    monitor.begin(Operation.page)!.end();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    expect(monitor.recording, isFalse);
    expect(monitor.report!.spans.single.operation, Operation.page);
  });
}
