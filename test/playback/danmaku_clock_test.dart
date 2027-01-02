import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/common/widgets/progress_bar/audio_video_progress_bar.dart';
import 'package:pilinarafuture/playback/danmaku_clock.dart';

void main() {
  var now = Duration.zero;
  late DanmakuClock clock;
  late List<DanmakuTime> times;
  Duration ms(int value) => Duration(milliseconds: value);
  setUp(() {
    now = Duration.zero;
    times = [];
    clock = DanmakuClock(now: () => now)..addListener(times.add);
  });
  tearDown(() => clock.close());

  testWidgets(
    'drag publishes once per display frame and cancellation restores actual time',
    (tester) async {
      clock.sample(ms(1300));
      for (var i = 1; i <= 200; i++) {
        clock.preview(ms(i * 10));
      }
      clock.sample(ms(1341));
      expect(times, [(ms: 1300, preview: false, replace: false)]);
      await tester.pump();
      expect(times.last, (ms: 2000, preview: true, replace: true));
      expect(times, hasLength(2));
      clock
        ..preview(ms(16))
        ..sample(ms(1379))
        ..cancelPreview(0);
      await tester.pump();
      expect(times.last, (ms: 1379, preview: false, replace: true));
      expect(times, hasLength(3));
      expect(clock.previewing, isFalse);
    },
  );

  testWidgets(
    'commit replaces queued preview even while paused and rejects stale samples',
    (tester) async {
      clock
        ..sample(ms(200))
        ..preview(ms(3000));
      await clock.seek(ms(9021), (_) async {}, () => 0);
      clock.sample(ms(270));
      await tester.pump();
      expect(times, hasLength(2));
      expect(times.last, (ms: 9021, preview: false, replace: true));
      clock
        ..sample(ms(9064))
        ..sample(ms(9064));
      expect(times.last, (ms: 9064, preview: false, replace: false));
      expect(times, hasLength(3));
      await clock.seek(ms(9064), (_) async {}, () => 0);
      expect(times.last.replace, isTrue);
      now = ms(1600);
      clock.sample(ms(100));
      expect(times.last.ms, 100);
    },
  );

  test('newer seek or source owns completion and only current failure can roll back', () async {
    final pending = Completer<void>();
    final first = clock.seek(ms(1000), (_) => pending.future, () => 45);
    await clock.seek(ms(5000), (_) async {}, () => 60);
    pending.completeError(StateError('superseded'));
    await expectLater(first, throwsStateError);
    expect(times.last.ms, 5000);
    await expectLater(
      clock.seek(ms(6400), (_) async => throw StateError('failed'), () => 5555),
      throwsStateError,
    );
    expect(times.last, (ms: 5555, preview: false, replace: true));
    final next = Completer<void>();
    final last = clock.seek(ms(6600), (_) => next.future, () => 777);
    clock.reset(ms(4));
    next.completeError(StateError('closed'));
    await expectLater(last, throwsStateError);
    expect(clock.current(0).ms, 4);
  });

  testWidgets('unmount cancels the last frame callback', (tester) async {
    clock
      ..preview(ms(120))
      ..close();
    await tester.pump();
    expect(times, isEmpty);
    expect(clock.listenerCount, 0);
  });

  testWidgets(
    'a cancelled thumb never commits and preview preserves subsecond position',
    (tester) async {
      const ink = Color(0xff112233);
      final committed = <int>[];
      final preview = <Duration>[];
      var cancelled = 0;
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 405,
              child: ProgressBar(
                progress: 1,
                total: 10,
                baseBarColor: ink,
                progressBarColor: ink,
                bufferedBarColor: ink,
                thumbColor: ink,
                thumbGlowColor: ink,
                onDragStart: (details) => preview.add(details.timeStamp),
                onDragUpdate: (details) => preview.add(details.timeStamp),
                onDragCancel: () => cancelled++,
                onSeek: committed.add,
              ),
            ),
          ),
        ),
      );
      final bar = find.byType(ProgressBar);
      final start = tester.getCenter(bar);
      final gesture = await tester.startGesture(start);
      await gesture.moveBy(const Offset(15, 0));
      await tester.pump();
      expect(preview.last, ms(5375));
      await gesture.cancel();
      await tester.pump();
      expect(cancelled, 1);
      expect(committed, isEmpty);
      expect(tester.renderObject<RenderProgressBar>(bar).progress, 1);
      final again = await tester.startGesture(start);
      await again.moveBy(const Offset(15, 0));
      await again.up();
      expect(committed, [5375]);
      expect(preview.last, ms(committed.single));
    },
  );
}
