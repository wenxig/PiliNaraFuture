import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/uploads/application/session.dart';
import 'package:pilinarafuture/features/uploads/domain/submission.dart';
import 'package:pilinarafuture/features/uploads/presentation/activity.dart';
import 'package:pilinarafuture/i18n/strings.dart';

import '../../fixtures/account.dart';
import 'fixtures.dart';

void main() {
  test(
    'only five finished jobs are retained, active jobs are never evicted',
    () async {
      final active = Completer<UploadResult>();
      final session = VideoUploads((input, _, job) {
        if (job.name == 'active') return active.future;
        return Future.value(const UploadResult(.accepted));
      }, AccountSelection());
      addTearDown(session.close);
      final first = session.start(sample(name: 'active'));
      for (var i = 0; i < 12; i++) {
        final job = session.start(sample(name: i.toString()));
        await job.done;
        expect(job.cancel(), isFalse);
      }
      expect(session.jobs.peek().map((job) => job.name), [
        '11',
        '10',
        '9',
        '8',
        '7',
        'active',
      ]);
      session.dismiss(first);
      expect(session.jobs.peek().last, same(first));
      active.complete(const UploadResult(.accepted));
      await first.done;
      expect(session.jobs.peek(), hasLength(5));
      session.dismiss(session.jobs.peek().first);
      expect(session.jobs.peek(), hasLength(4));
    },
  );

  test('changing playback account preserves uploads and submission cannot be undone', () async {
    final accounts = AccountSelection();
    final pending = Completer<UploadResult>();
    final session = VideoUploads((_, _, job) {
      job.advance(.transferring, .5);
      return pending.future;
    }, accounts);
    addTearDown(session.close);
    final job = session.start(sample());
    accounts.apply({.video: fixtureAccount()}, hasLogin: true);
    expect(job.acceptsProgress, isTrue);
    job
      ..advance(.transferring, .38)
      ..advance(.preparing, .83);
    expect(job.progress.peek(), .5);
    job.advance(.submitting, .94);
    expect(job.cancel(), isFalse);
    accounts.apply({.main: fixtureAccount()}, hasLogin: true);
    expect(job.token.isCancelled, isFalse);
    pending.complete(const UploadResult(.accepted));
    expect((await job.done).ok, isTrue);
    expect(session.jobs.peek(), isEmpty);
    job.advance(.transferring, .8);
    expect(job.progress.peek(), 1);
  });

  test(
    'closing the application cancels each request then waits for cleanup once',
    () async {
      final drained = Completer<void>();
      final pending = Completer<void>();
      final session = VideoUploads((_, _, job) async {
        await job.token.whenCancel;
        await pending.future;
        drained.complete();
        return const UploadResult(.failed);
      }, AccountSelection());
      final first = session.start(sample());
      final closing = session.close();
      expect(session.close(), same(closing));
      expect(first.token.isCancelled, isTrue);
      expect(drained.isCompleted, isFalse);
      pending.complete();
      await closing;
      expect(drained.isCompleted, isTrue);
      expect((await first.done).status, UploadStatus.cancelled);
      expect(() => session.start(sample()), throwsStateError);
    },
  );

  for (final reduced in [false, true]) {
    testWidgets(
      'a detached task resumes its meter and accepts cancellation, reduced=$reduced',
      (tester) async {
        final session = VideoUploads((_, _, job) async {
          await job.token.whenCancel;
          return const UploadResult(.cancelled, message: 'cancelled');
        }, AccountSelection());
        final job = session.start(sample());
        Widget view() => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              disableAnimations: reduced,
              textScaler: const TextScaler.linear(1.6),
            ),
            child: Material(
              child: Center(
                child: SizedBox(
                  width: 280,
                  child: UploadActivity(uploads: session, job: job),
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(view());
        await tester.pumpAndSettle();
        expect(find.byTooltip(tr('upload.cancel')), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        job.advance(.transferring, .42);
        await tester.pumpWidget(view());
        await tester.pump();
        expect(find.text('42.0%'), findsOneWidget);
        job.advance(.assembling, .9);
        await tester.pump();
        if (reduced) {
          expect(
            tester
                .widget<LinearProgressIndicator>(
                  find.byType(LinearProgressIndicator),
                )
                .value,
            .9,
          );
        }
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip(tr('upload.cancel')));
        await tester.pumpAndSettle();
        expect(job.result.peek()?.status, UploadStatus.cancelled);
        expect(find.byTooltip(tr('upload.cancel')), findsNothing);
        expect(find.byTooltip(tr('upload.dismiss')), findsOneWidget);
        await tester.tap(find.byTooltip(tr('upload.dismiss')));
        expect(session.jobs.peek(), isEmpty);
        await session.close();
      },
    );
  }
}
