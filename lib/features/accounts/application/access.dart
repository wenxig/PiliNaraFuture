import 'dart:async';

import 'package:pilinarafuture/domain/elapsed.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/login/captcha_config.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

typedef Phone = ({int prefix, String number});
typedef CaptchaProof = ({
  String challenge,
  String seccode,
  String validate,
  String? token,
});
typedef IsCurrent = bool Function();
typedef PresentCaptcha = Future<CaptchaProof?> Function(
  LoginCaptcha registration,
);

sealed class LoginStep<T> {
  const LoginStep();
}

final class Issued<T> extends LoginStep<T> {
  const Issued(this.value);
  final T value;
}

final class NeedsCaptcha extends LoginStep<Never> {
  const NeedsCaptcha(this.registration);
  final LoginCaptcha? registration;
}

sealed class PasswordResult {
  const PasswordResult();
}

final class SignedIn extends PasswordResult {
  const SignedIn(this.account);
  final LoginAccount account;
}

final class PhoneCheck extends PasswordResult {
  const PhoneCheck({
    required this.token,
    required this.requestId,
    required this.source,
    required this.url,
  });
  final String token, requestId, source, url;
}

/// A proof is bound to the registration and form submission that produced it.
/// A refreshed challenge always replaces all three registration fields.
final class LoginChallenges {
  const LoginChallenges({
    required this._register,
    required this._present,
    this._unavailable,
  });
  final Future<LoadingState<LoginCaptcha>> Function() _register;
  final Future<bool> Function(String gt)? _unavailable;
  final PresentCaptcha _present;

  Future<CaptchaProof?> solve(
    LoginCaptcha? registration, {
    required bool refreshable,
    required IsCurrent current,
  }) async {
    if (!current()) return null;
    LoginCaptcha? session = registration ?? (await _register()).data;
    if (!current()) return null;
    if (refreshable && _unavailable != null) {
      session = await resolveLoginCaptcha(
        session,
        isUnavailable: _unavailable,
        refresh: () async {
          if (!current()) return null;
          return (await _register()).dataOrNull;
        },
      );
      if (!current()) return null;
      if (session == null) {
        throw const Failure(null, kind: FailureKind.unavailable);
      }
    }
    final proof = await _present(session);
    return current() ? proof : null;
  }

  /// Each extra attempt requires a successful interactive challenge. Never
  /// replay credentials automatically after a failed or cancelled challenge.
  Future<T?> submit<T>({
    required Future<LoadingState<LoginStep<T>>> Function(CaptchaProof? proof)
    request,
    required IsCurrent current,
    required bool refreshable,
  }) async {
    CaptchaProof? proof;
    while (current()) {
      final result = await request(proof);
      if (!current()) return null;
      switch (result.data) {
        case Issued(:final value):
          return value;
        case NeedsCaptcha(:final registration):
          proof = await solve(
            registration,
            refreshable: refreshable,
            current: current,
          );
          if (proof == null) return null;
      }
    }
    return null;
  }
}

/// One form submission at a time. Changing tabs or editing the submitted
/// fields retires its callbacks, including a late return from a native view.
final class LoginAttempt {
  Object? _active;
  final busy = signal(false);
  void invalidate() {
    _active = null;
    busy.value = false;
  }

  Future<void> run(
    Future<void> Function(IsCurrent current) task, {
    required void Function(Failure) onError,
  }) async {
    if (_active != null) return;
    final token = _active = Object();
    bool current() => identical(token, _active);
    busy.value = true;
    try {
      await task(current);
    } on Failure catch (error) {
      if (current()) onError(error);
    } catch (_) {
      if (current()) onError(const Failure(null, kind: FailureKind.network));
    } finally {
      if (current()) invalidate();
    }
  }
}

/// One accepted SMS delivery, scoped to the exact prefix and number. Validity
/// is determined by elapsed time, independently of timer callback delays.
final class SmsDelivery {
  SmsDelivery({Duration Function()? now}) : _now = now ?? elapsedTime;
  final Duration Function() _now;
  final cooldown = signal(0);
  Timer? _timer;
  Phone? _phone;
  late Duration _sent;
  String? _key;

  String? keyFor(Phone phone) => phone == _phone ? _key : null;
  bool get expired =>
      _phone == null || _now() - _sent > const Duration(minutes: 5);

  void delivered(Phone phone, String key) {
    _timer?.cancel();
    _phone = phone;
    _key = key;
    _sent = _now();
    cooldown.value = 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final value = 60 - (_now() - _sent).inSeconds;
      if (value <= 0) timer.cancel();
      cooldown.value = value.clamp(0, 60);
    });
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _phone = null;
    _key = null;
  }
}
