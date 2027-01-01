import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/time_range_editor.dart';
import 'package:pilinarafuture/design/value_menu.dart';
import 'package:pilinarafuture/features/video/application/clip.dart';
import 'package:pilinarafuture/features/video/data/encoding_job.dart';
import 'package:pilinarafuture/features/video/presentation/clip.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/state/signals.dart';

void main() {
  test(
    'cancel, failure and save release only the temporary pause they hold',
    () async {
      final session = ClipExport();
      var authorized = true;
      var playing = true;
      var resumes = 0;
      var saves = 0;
      Future<void> run(String? choice, {bool fail = false}) =>
          session.run<String>(
            current: () => true,
            pause: () async => playing ? () => authorized : null,
            resume: () async {
              resumes++;
            },
            choose: () async => choice,
            export: (_) async {
              if (fail) throw StateError('failed');
              saves++;
            },
          );
      await run(null);
      expect(resumes, 1);
      await expectLater(run('clip', fail: true), throwsStateError);
      expect(resumes, 2);
      await run('clip');
      expect(resumes, 3);
      authorized = false;
      await run('clip');
      playing = false;
      authorized = true;
      await run('clip');
      expect(resumes, 3);
      expect(saves, 3);
    },
  );

  test(
    'only one chooser can open and a replaced source cannot export or resume',
    () async {
      final session = ClipExport();
      final selected = Completer<String>();
      final open = Completer<void>();
      var current = true;
      var pauses = 0;
      Future<void> run() => session.run<String>(
        current: () => current,
        pause: () async {
          pauses++;
          return () => true;
        },
        resume: () async => fail('stale resume'),
        choose: () {
          open.complete();
          return selected.future;
        },
        export: (_) async => fail('stale export'),
      );
      final pending = run();
      await open.future;
      await run();
      expect(pauses, 1);
      current = false;
      selected.complete('clip');
      await pending;
      await run();
      expect(pauses, 1);
    },
  );

  test(
    'native acquisition can finish after cancel without starting or leaking',
    () async {
      final job = EncodingJob<int>();
      final handle = Completer<int>();
      final released = <int>[];
      final result = job.run(
        acquire: () => handle.future,
        start: (_) => fail('cancelled'),
        release: released.add,
      );
      job
        ..finish(false)
        ..finish(true);
      expect(released, isEmpty);
      handle.complete(17);
      expect(await result, isFalse);
      expect(released, [17]);
      job.finish(false);
      expect(released, [17]);
    },
  );

  test(
    'setup error, shutdown and cancellation release once outside the callback',
    () async {
      for (final success in [null, true, false]) {
        final job = EncodingJob<int>();
        final released = <int>[];
        final result = job.run(
          acquire: () async => 5,
          start: (id) {
            if (success == null) throw StateError('setup');
            job
              ..finish(success)
              ..finish(!success);
            expect(released, isEmpty);
          },
          release: released.add,
        );
        if (success == null) {
          await expectLater(result, throwsStateError);
        } else {
          expect(await result, success);
        }
        expect(released, [5]);
        expect(job.finished, isTrue);
      }
    },
  );

  testWidgets('a zero length selection cannot start encoding', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final future = chooseVideoClip(
      tester.element(find.byType(Scaffold)),
      streams: const {
        16: (url: 'hidden', title: '360p'),
        80: (url: 'selected', title: '1080p'),
      },
      formats: const {80: '1080p', 120: '4K'},
      position: 1.0,
      duration: 10.0,
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<ValueMenu<int>>(find.byType(ValueMenu<int>)).value,
      80,
    );
    expect(
      tester.widget<TextButton>(find.byType(TextButton).last).onPressed,
      isNull,
    );
    final editor = tester.widget<TimeRangeEditor>(find.byType(TimeRangeEditor));
    editor.onChanged((start: 1.0, end: 2.0));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextButton).last);
    await tester.pumpAndSettle();
    final clip = await future;
    expect(clip?.url, 'selected');
    expect(clip?.range, (start: 1.0, end: 2.0));
  });

  testWidgets(
    'back cancels encoding once and shutdown preserves a covering dialog',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final page = tester.element(find.byType(Scaffold));
      var cancelled = 0;
      var done = Completer<bool>();
      Future<Outcome> run() => showClipProgress(
        page,
        progress: signal(0.0),
        convert: () => done.future,
        cancel: () {
          cancelled++;
          done.complete(false);
        },
      );
      final first = run();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(await first, Outcome.cancelled);
      expect(cancelled, 1);
      done = Completer<bool>();
      final second = run();
      await tester.pumpAndSettle();
      unawaited(
        showAppDialog<void>(
          context: page,
          builder: (_) => const AlertDialog(title: Text('unrelated')),
        ),
      );
      await tester.pumpAndSettle();
      done.complete(true);
      await tester.pumpAndSettle();
      expect(await second, Outcome.success);
      expect(cancelled, 1);
      expect(find.text('unrelated'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    },
  );
}
