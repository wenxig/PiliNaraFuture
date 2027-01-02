import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/qr_login.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void main() {
  const first = Success((authCode: 'one', url: 'first'));
  const second = Success((authCode: 'two', url: 'second'));
  final login = LoginAccount.fromSession({}, [
    {'name': 'DedeUserID', 'value': '20'},
    {'name': 'bili_jct', 'value': 'fixture'},
    {'name': 'SESSDATA', 'value': 'fixture'},
  ]);

  test(
    'a second refresh wins even when the previous generation arrives late',
    () {
      fakeAsync((clock) {
        final old = Completer<LoadingState<LoginCode>>();
        var requests = 0;
        final polled = <String>[];
        final qr =
            QrLogin(
                now: () => clock.elapsed,
                issue: () async => ++requests == 1 ? old.future : second,
                poll: (key) async {
                  polled.add(key);
                  return const Failure('waiting');
                },
                accept: (_) async => fail('pending poll'),
              )
              ..setVisible(true)
              ..setVisible(true);
        expect(requests, 1);
        qr.refresh();
        clock.flushMicrotasks();
        expect(qr.code.value, second);
        old.complete(first);
        clock.elapse(const Duration(seconds: 1));
        expect(qr.remaining.value, 179);
        expect(qr.message.value, 'waiting');
        expect(polled, ['two']);
        qr.dispose();
        expect(clock.periodicTimerCount, 0);
      });
    },
  );

  test('slow polls never overlap, stale approval cannot persist or stop the new timer', () {
    fakeAsync((clock) {
      final old = Completer<LoadingState<LoginAccount>>();
      final fresh = Completer<LoadingState<LoginAccount>>();
      var requests = 0;
      final accepted = <LoginAccount>[];
      final polled = <String>[];
      final qr = QrLogin(
        now: () => clock.elapsed,
        issue: () async => ++requests == 1 ? first : second,
        poll: (key) {
          polled.add(key);
          return key == 'one' ? old.future : fresh.future;
        },
        accept: (user) async {
          accepted.add(user);
        },
      )..setVisible(true);
      clock.elapse(const Duration(seconds: 6));
      expect(polled, ['one']);
      qr.refresh();
      clock.elapse(const Duration(seconds: 1));
      old.complete(Success(login));
      clock.elapse(const Duration(seconds: 5));
      expect(accepted, isEmpty);
      expect(polled, ['one', 'two']);
      expect(qr.remaining.value, 174);
      fresh.complete(Success(login));
      clock.elapse(const Duration(seconds: 4));
      expect(accepted, [same(login)]);
      expect(qr.state.value, ScanState.accepted);
      expect(clock.periodicTimerCount, 0);
      qr.dispose();
    });
  });

  test('hidden, expired and disposed attempts cannot deliver a login', () {
    for (final stop in ['hidden', 'expired', 'disposed']) {
      fakeAsync((clock) {
        final pending = Completer<LoadingState<LoginAccount>>();
        var requests = 0;
        var extra = Duration.zero;
        var writes = 0;
        final qr = QrLogin(
          now: () => clock.elapsed + extra,
          issue: () async => ++requests == 1 ? first : second,
          poll: (_) => pending.future,
          accept: (_) async {
            writes++;
          },
        )..setVisible(true);
        clock.elapse(const Duration(seconds: 1));
        switch (stop) {
          case 'hidden':
            qr.setVisible(false);
          case 'expired':
            extra = const Duration(minutes: 4);
          case 'disposed':
            qr.dispose();
        }
        pending.complete(Success(login));
        clock.flushMicrotasks();
        expect(writes, 0);
        if (stop == 'expired') {
          expect(qr.remaining.value, 0);
          expect(qr.state.value, ScanState.expired);
        }
        if (stop == 'hidden') {
          clock.elapse(const Duration(minutes: 4));
          qr.setVisible(true);
          clock.flushMicrotasks();
          expect(qr.code.value, second);
          expect(qr.remaining.value, 180);
          expect(qr.state.value, ScanState.waiting);
        }
        qr.dispose();
        expect(clock.periodicTimerCount, 0);
      });
    }
  });

  test('transport failures release the poll, remote expiration and failed writes stop it', () {
    fakeAsync((clock) {
      var calls = 0;
      var writes = 0;
      final qr = QrLogin(
        now: () => clock.elapsed,
        issue: () async => first,
        poll: (_) async => switch (++calls) {
          1 => throw StateError('offline'),
          2 => const Failure(null, code: 86038),
          _ => Success(login),
        },
        accept: (_) {
          writes++;
          throw StateError('disk');
        },
      )..setVisible(true);
      clock.elapse(const Duration(seconds: 1));
      expect(qr.state.value, ScanState.failed);
      clock.elapse(const Duration(seconds: 6));
      expect(qr.state.value, ScanState.expired);
      expect(qr.remaining.value, 0);
      expect(calls, 2);
      qr.refresh();
      clock.elapse(const Duration(seconds: 6));
      expect(writes, 1);
      expect(calls, 3);
      expect(qr.state.value, ScanState.failed);
      expect(clock.periodicTimerCount, 0);
      qr.dispose();
    });
  });

  test('issuance failure can retry, and incomplete sessions are rejected', () {
    expect(() => LoginAccount.fromSession({}, []), throwsFormatException);
    fakeAsync((clock) {
      var issued = false;
      final qr = QrLogin(
        now: () => clock.elapsed,
        issue: () async => issued ? first : throw StateError('offline'),
        poll: (_) async => const Failure(null),
        accept: (_) async => fail('pending poll'),
      )..setVisible(true);
      clock.flushMicrotasks();
      expect(qr.code.value, isA<Failure>());
      issued = true;
      qr.refresh();
      clock.flushMicrotasks();
      expect(qr.code.value, first);
      qr.dispose();
    });
  });
}
