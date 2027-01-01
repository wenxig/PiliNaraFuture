import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/access.dart';
import 'package:pilinarafuture/features/accounts/application/verification.dart';
import 'package:pilinarafuture/features/accounts/data/login_response.dart';
import 'package:pilinarafuture/models/login/captcha_config.dart';

void main() {
  const initial = (gt: 'gt', challenge: 'old', token: 'old');
  const next = (gt: 'valid', challenge: 'new', token: 'new');
  const answer = (
    challenge: 'returned',
    seccode: 'proof',
    validate: 'answer',
    token: 'new',
  );
  Response<dynamic> reply(int code, Map<String, dynamic>? data) => Response(
    requestOptions: RequestOptions(),
    data: {'code': code, 'data': data},
  );
  test('a proof is complete and bound to the registration token', () {
    const fields = {
      'geetest_challenge': 'returned',
      'geetest_seccode': 'code',
      'geetest_validate': 'value',
    };
    for (final key in fields.keys) {
      expect(parseProof(initial, {...fields, key: ''}), isNull);
      expect(parseProof(initial, {...fields, key: false}), isNull);
    }
    expect(parseProof(initial, {...fields, 'token': 'foreign'}), (
      challenge: 'returned',
      seccode: 'code',
      validate: 'value',
      token: 'old',
    ));
  });

  test(
    'verification stops on dismissal, stale proofs or disposal at any stage',
    () async {
      const data = {
        'token': 'old',
        'geetest': {'gt': 'gt', 'challenge': 'old'},
      };
      for (final stop in [
        'initial',
        'register',
        'present',
        'dismissed',
        'replaced',
        'validate',
        'done',
      ]) {
        var active = stop != 'initial';
        final calls = <String>[];
        final result = await verifyVoucher(
          'voucher',
          current: () => active,
          register: (voucher) async {
            calls.add('register');
            expect(voucher, 'voucher');
            if (stop == 'register') active = false;
            return const Success(data);
          },
          present: (registration) async {
            calls.add('present');
            expect(registration, initial);
            if (stop == 'present') active = false;
            if (stop == 'dismissed') return null;
            return (
              challenge: 'returned',
              seccode: 'code',
              validate: 'value',
              token: stop == 'replaced' ? 'new' : 'old',
            );
          },
          validate:
              ({
                required challenge,
                required seccode,
                required token,
                required validate,
              }) async {
                calls.add('validate');
                expect(
                  [challenge, seccode, token, validate],
                  ['returned', 'code', 'old', 'value'],
                );
                if (stop == 'validate') active = false;
                return const Success({'is_valid': 1, 'grisk_id': 'ok'});
              },
        );
        expect(calls, switch (stop) {
          'initial' => <String>[],
          'register' => ['register'],
          'present' || 'dismissed' || 'replaced' => ['register', 'present'],
          _ => ['register', 'present', 'validate'],
        });
        expect(result, stop == 'done' ? const Success('ok') : null);
      }
    },
  );

  test('login responses only take the documented branches used by the existing client', () {
    const url =
        'https://example.test/?gee_gt=gt&gee_challenge=old&recaptcha_token=old';
    final challenge = LoginResponse.password(reply(-105, {'url': url})).data;
    expect((challenge as NeedsCaptcha).registration, initial);
    expect(LoginResponse.password(reply(-1, {'url': url})), isA<Failure>());
    expect(LoginResponse.password(reply(-105, {})), isA<Failure>());
    final secondary =
        LoginResponse.password(
              reply(0, {
                'status': 2,
                'url': 'https://example.test/?tmp_token=tmp&request_id=id&source=app',
              }),
            ).data
            as Issued<PasswordResult>;
    expect((secondary.value as PhoneCheck).requestId, 'id');
    expect(
      LoginResponse.password(reply(0, {'status': 2, 'url': 'missing'})),
      isA<Failure>(),
    );
    expect(LoginResponse.password(reply(0, {})), isA<Failure>());
    final account =
        LoginResponse.password(
              reply(0, {
                'token_info': <String, dynamic>{},
                'cookie_info': {
                  'cookies': [
                    {'name': 'DedeUserID', 'value': '24'},
                    {'name': 'bili_jct', 'value': 'test'},
                    {'name': 'SESSDATA', 'value': 'fixture'},
                  ],
                },
              }),
            ).data
            as Issued<PasswordResult>;
    expect((account.value as SignedIn).account.mid, 24);
    expect(
      (LoginResponse.sms(reply(-105, {})).data as NeedsCaptcha).registration,
      isNull,
    );
    expect(
      (LoginResponse.sms(reply(0, {'recaptcha_url': url})).data as NeedsCaptcha)
          .registration,
      initial,
    );
    final sms = LoginResponse.sms(
      reply(0, {'recaptcha_url': '', 'captcha_key': 'ok'}),
    ).data;
    expect((sms as Issued<String>).value, 'ok');
    expect(LoginResponse.sms(reply(0, {'recaptcha_url': ''})), isA<Failure>());
  });

  test('a retry after interactive confirmation receives only the replacement registration', () async {
    final prompts = <LoginCaptcha>[];
    final requests = <CaptchaProof?>[];
    final flow = LoginChallenges(
      register: () async => const Success(next),
      unavailable: (gt) async => gt == initial.gt,
      present: (session) async {
        prompts.add(session);
        return answer;
      },
    );
    final key = await flow.submit<String>(
      current: () => true,
      refreshable: true,
      request: (proof) async {
        requests.add(proof);
        return proof == null
            ? const Success(NeedsCaptcha(initial))
            : const Success(Issued('ok'));
      },
    );
    expect(key, 'ok');
    expect(prompts, [next]);
    expect(requests, [null, answer]);
  });

  test('no automatic replay after cancellation, changed input or a server rejection', () async {
    for (final stop in ['cancel', 'edit', 'reject']) {
      var calls = 0;
      var active = true;
      final flow = LoginChallenges(
        register: () async => const Success(next),
        present: (_) async {
          if (stop == 'edit') active = false;
          return stop == 'cancel' ? null : answer;
        },
      );
      final result = flow.submit<String>(
        current: () => active,
        refreshable: false,
        request: (_) async {
          calls++;
          if (stop == 'reject') return const Failure('rejected');
          return const Success(NeedsCaptcha(null));
        },
      );
      if (stop == 'reject') {
        await expectLater(result, throwsA(isA<Failure>()));
      } else {
        expect(await result, isNull);
      }
      expect(calls, 1);
    }
  });

  test(
    'form edits retire earlier requests without unlocking a newer attempt',
    () async {
      final attempt = LoginAttempt();
      final pending = Completer<void>();
      final fresh = Completer<void>();
      var calls = 0;
      final errors = <Failure>[];
      Future<void> start(Completer<void> gate) => attempt.run((active) async {
        calls++;
        await gate.future;
        if (active()) throw const Failure('current');
      }, onError: errors.add);
      final first = start(pending);
      await start(pending);
      expect(calls, 1);
      attempt.invalidate();
      final second = start(fresh);
      pending.complete();
      await first;
      expect(attempt.busy.value, isTrue);
      expect(errors, isEmpty);
      fresh.complete();
      await second;
      expect(attempt.busy.value, isFalse);
      expect(errors, [const Failure('current')]);
    },
  );

  test('SMS delivery keeps prefix and phone identity and expires against elapsed time', () {
    fakeAsync((clock) {
      var extra = Duration.zero;
      final delivery = SmsDelivery(now: () => clock.elapsed + extra);
      const phone = (number: '100', prefix: 86);
      delivery.delivered(phone, 'first');
      expect(delivery.keyFor((number: '100', prefix: 1)), isNull);
      expect(delivery.keyFor((number: '101', prefix: 86)), isNull);
      expect(delivery.keyFor(phone), 'first');
      clock.elapse(const Duration(seconds: 11));
      expect(delivery.cooldown.value, 49);
      delivery.delivered(phone, 'second');
      expect(clock.periodicTimerCount, 1);
      expect(delivery.keyFor(phone), 'second');
      extra = const Duration(minutes: 4);
      clock.elapse(const Duration(seconds: 2));
      expect(clock.periodicTimerCount, 0);
      expect(delivery.cooldown.value, 0);
      expect(delivery.expired, isFalse);
      extra = const Duration(minutes: 5);
      expect(delivery.expired, isTrue);
      delivery.dispose();
      expect(delivery.keyFor(phone), isNull);
    });
  });
}
