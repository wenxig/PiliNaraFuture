import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/browser_ready.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/m3e_loading_indicator.dart';
import 'package:pilinarafuture/platform/browser_startup.dart';

void main() {
  test('cold config touches no browser and only the latest policy is applied before first use', () async {
    final session = BrowserStartup(defer: true);
    final calls = <String>[];
    await session.configureProxy(() async => calls.add('unused'));
    await session.writeCookies(() async => calls.add('cookies'), startup: true);
    await session.configureProxy(() async => calls.add('proxy'));
    expect(calls, isEmpty);
    await Future.wait([session.prepare(), session.prepare()]);
    expect(calls, ['proxy', 'cookies']);
    await session.configureProxy(() async => calls.add('changed'));
    expect(calls.last, 'changed');
    await session.prepare();
    expect(calls, ['proxy', 'cookies', 'changed']);
  });

  test(
    'platforms with eager configuration keep their original ordering',
    () async {
      final session = BrowserStartup(defer: false);
      final calls = <String>[];
      await session.configureProxy(() async => calls.add('proxy'));
      await session.writeCookies(
        () async => calls.add('cookies'),
        startup: true,
      );
      expect(calls, ['proxy', 'cookies']);
      expect(await session.readCookies(() async => calls.length), 2);
    },
  );

  test('logout clears persisted data immediately and replaces deferred account state', () async {
    final session = BrowserStartup(defer: true);
    final calls = <String>[];
    await session.writeCookies(() async => calls.add('restore'), startup: true);
    await session.writeCookies(() async => calls.add('clear'));
    expect(calls, ['clear']);
    await session.prepare();
    expect(calls, ['clear']);
  });

  test(
    'a change during platform startup finishes before the first page or read',
    () async {
      final session = BrowserStartup(defer: true);
      final calls = <String>[];
      final started = Completer<void>();
      final waiting = Completer<void>();
      await session.configureProxy(() async {
        started.complete();
        await waiting.future;
        calls.add('old');
      });
      await session.writeCookies(
        () async => calls.add('restore'),
        startup: true,
      );
      final opening = session.prepare().then((_) => calls.add('open'));
      await started.future;
      final clearing = session.writeCookies(() async => calls.add('clear'));
      final latest = session.configureProxy(() async => calls.add('new'));
      final reading = session.readCookies(() async => calls.add('read'));
      expect(calls, isEmpty);
      waiting.complete();
      await Future.wait([clearing, latest, opening, reading]);
      expect(calls.take(3), ['old', 'new', 'clear']);
      expect(calls.skip(3), unorderedEquals(['open', 'read']));
    },
  );

  test(
    'no first request with stale proxy or cookies after a failed platform call',
    () async {
      final session = BrowserStartup(defer: true);
      var attempts = 0, logouts = 0, reads = 0;
      await session.configureProxy(() async {
        if (++attempts == 1) throw StateError('unavailable');
      });
      await expectLater(
        session.readCookies(() async => reads++),
        throwsStateError,
      );
      expect(reads, 0);
      await expectLater(
        session.writeCookies(() async {
          if (++logouts <= 2) throw StateError('unavailable');
        }),
        throwsStateError,
      );
      await expectLater(
        session.readCookies(() async => reads++),
        throwsStateError,
      );
      expect(reads, 0);
      await session.readCookies(() async => reads++);
      expect((reads, logouts, attempts), (1, 3, 2));
    },
  );

  test('a later account change supersedes a failed cookie write', () async {
    final session = BrowserStartup(defer: true);
    final update = Completer<void>();
    var old = 0, newer = 0;
    final previous = expectLater(
      session.writeCookies(() async {
        old++;
        await update.future;
        throw StateError('unavailable');
      }),
      throwsStateError,
    );
    final next = session.writeCookies(() async => newer++);
    update.complete();
    await Future.wait([previous, next]);
    await session.prepare();
    expect((old, newer), (1, 1));
  });

  testWidgets(
    'a failed initialization can retry without constructing the browser early',
    (tester) async {
      final initial = Completer<void>();
      var attempts = 0, builds = 0;
      Widget host(bool reduced) => MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: BrowserReady(
              onReady: () async {
                if (++attempts == 1) await initial.future;
              },
              builder: (_) {
                builds++;
                return const Text('Ready');
              },
            ),
          ),
        ),
      );
      await tester.pumpWidget(host(false));
      await tester.pump();
      expect(find.byType(M3ELoadingIndicator), findsOneWidget);
      await tester.pumpWidget(host(true));
      expect(find.byType(M3ELoadingIndicator), findsNothing);
      expect(find.byIcon(Icons.hourglass_empty), findsOneWidget);
      expect(attempts, 1);
      initial.completeError(StateError('private'));
      await tester.pumpAndSettle();
      expect(builds, 0);
      expect(find.textContaining('private'), findsNothing);
      await tester.tap(find.byIcon(Icons.refresh));
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.text('Ready'), findsOneWidget);
      expect(builds, 1);
    },
  );

  testWidgets('a dismissed surface stays closed after the platform responds', (
    tester,
  ) async {
    final wait = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        home: BrowserReady(
          onReady: () => wait.future,
          builder: (_) => throw StateError('too late'),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    wait.complete();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
