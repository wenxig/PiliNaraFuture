import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/first_frame.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/export.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/timeline.dart';
import 'package:pilinarafuture/pages/setting/pages/performance_summary.dart';
import 'package:pilinarafuture/pages/setting/pages/performance_timeline.dart';
import 'package:pilinarafuture/playback/session.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadChineseStrings);

  test(
    'resource windows count pending work only once and freeze on stop',
    () async {
      final old = PlaybackSession();
      final capture = Recording();
      final session = PlaybackSession();
      old
        ..close()
        ..close();
      final slot = RequestSlot();
      final gate = Completer<void>();
      final first = slot.run((_) => gate.future);
      expect(slot.run((_) async => fail('joined')), same(first));
      final concurrent = Recording();
      await slot.run((_) async {}, replace: true);
      slot.close();
      capture.stop();
      session
        ..close()
        ..close();
      gate.complete();
      await first;
      final report = capture.report();
      final counts = jsonDecode(utf8.decode(encodeReport(report)))['activity'];
      expect(counts['playback'], {
        'initial': 1,
        'opened': 1,
        'released': 1,
        'remaining': 1,
      });
      expect(counts['read'], {
        'initial': 0,
        'opened': 2,
        'released': 1,
        'remaining': 1,
      });
      expect(report.readable, contains(tr('performance.resource.playback')));
      final other = concurrent.report();
      expect(other.activity[ResourceKind.playback]!.remaining, 0);
      expect(other.activity[ResourceKind.read]!.remaining, 0);
      expect(other.activity[ResourceKind.read]!.initial, 1);
      expect(Recording().report().activity, isEmpty);
    },
  );

  test(
    'queued media work uses the new source and retains its own wait',
    () async {
      final clock = Recording();
      final player = PlaybackSession(
        observe: (op) => clock.begin(op, Scene.video),
      );
      final gate = Completer<void>();
      final old = player.open(autoplay: true, prepare: (_) => gate.future);
      final fresh = player.open(
        autoplay: true,
        prepare: (_) async {
          await clock.measure(Operation.mediaOpen, Scene.video, () async {});
        },
      );
      gate.complete();
      await Future.wait([old, fresh]);
      player.close();
      final spans = clock.report().spans;
      expect(spans.map((s) => (s.operation, s.parent)), [
        (Operation.mediaSource, null),
        (Operation.mediaSource, null),
        (Operation.mediaWait, 1),
        (Operation.mediaOpen, 1),
      ]);
      final timeline = OperationTimeline(spans, operation: Operation.mediaOpen);
      expect(timeline.count(null), 1);
      expect(timeline.group(3).items.map((item) => item.sample.id), [1, 2, 3]);
    },
  );

  test('nested timing carries through sync work without absorbing detached callbacks', () async {
    final monitor = PerformanceMonitor()..start();
    addTearDown(monitor.dispose);
    final cover = FirstFrame(monitor: monitor);
    final trigger = Completer<void>();
    late Future<void> stale;
    await cover.loading(
      () => monitor.measure(Operation.videoDetails, () async {
        await Future<void>.value();
        monitor.measureSync(Operation.decode, () {
          monitor.begin(Operation.commentTree)?.end();
          stale = trigger.future.then((_) {
            monitor.begin(Operation.api)?.end();
          });
        });
      }),
    );
    cover
      ..finish()
      ..dispose();
    trigger.complete();
    await stale;
    await monitor.stop();
    expect(monitor.report!.spans.map((s) => (s.operation, s.parent)), [
      (Operation.firstPicture, null),
      (Operation.videoDetails, 0),
      (Operation.decode, 1),
      (Operation.commentTree, 2),
      (Operation.api, null),
    ]);
  });

  test('overlap, child outliving parent and zero durations use wall time', () {
    var now = 50;
    final recording = Recording(nowUs: () => now);
    final root = recording.begin(Operation.page, Scene.home)!;
    now = 60;
    final a = root.run(() => recording.begin(Operation.api, Scene.home))!;
    now = 70;
    final b = root.run(() => recording.begin(Operation.decode, Scene.home))!;
    now = 80;
    a.end(Outcome.failed);
    now = 90;
    root.end();
    now = 100;
    b.end();
    recording.begin(Operation.page, Scene.settings)?.end();
    final timeline = OperationTimeline(recording.report().spans);
    expect(timeline.count(Outcome.failed), 1);
    final branch = timeline.group(timeline.sample(Outcome.failed, 0).id);
    expect(branch.durationUs, 50);
    expect(branch.items.map((row) => row.depth), [0, 1, 1]);
    expect(branch.position(branch.items.last.sample), (start: .4, length: .6));
    final single = timeline.group(3);
    expect(single.position(single.items.single.sample), (
      start: 0.0,
      length: 0.0,
    ));
  });

  test(
    'maximum-size narrow chain preserves depths without recursive walks',
    () {
      final timeline = OperationTimeline([
        for (var i = 0; i < 8192; i++)
          (
            id: i,
            parent: i == 0 ? null : i - 1,
            operation: Operation.api,
            scene: Scene.video,
            startUs: i,
            durationUs: 8192 - i,
            outcome: Outcome.success,
          ),
      ]);
      expect(timeline.count(null), 8192);
      expect(timeline.group(8191).items.last.depth, 8191);
    },
  );

  for (final reduced in [false, true]) {
    testWidgets(
      'filter failures and inspect successful related work, reduced $reduced',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(336, 760));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        var time = 0;
        final recording = Recording(nowUs: () => time);
        final root = recording.begin(Operation.firstPicture, Scene.video)!;
        time = 100;
        root.run(() {
          recording.begin(Operation.playUrl, Scene.video)?.end();
          recording.begin(Operation.api, Scene.video)?.end(Outcome.failed);
        });
        time = 150;
        root.end();
        final report = recording.report();
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: reduced,
                textScaler: const TextScaler.linear(1.6),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showOperationTimeline(context, report),
                  child: const Text('show'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('show'));
        await tester.pumpAndSettle();
        final failed = find.text('失败 · 1');
        await tester.ensureVisible(failed);
        await tester.pumpAndSettle();
        await tester.tap(failed);
        await tester.pumpAndSettle();
        expect(find.textContaining('#0  '), findsNothing);
        expect(find.textContaining('#1  '), findsNothing);
        await tester.tap(find.textContaining('#2  '));
        await tester.pumpAndSettle();
        expect(find.text(tr('performance.trace')), findsOneWidget);
        expect(find.textContaining('#0  '), findsOneWidget);
        expect(find.textContaining('#1  '), findsOneWidget);
        await tester.tap(find.byType(CloseButton).last);
        await tester.pumpAndSettle();
        expect(find.textContaining('#0  '), findsNothing);
        expect(find.textContaining('#2  '), findsOneWidget);
        await tester.tap(find.byType(CloseButton));
        await tester.pumpAndSettle();
        expect(find.text('show'), findsOneWidget);
      },
    );
  }
}
