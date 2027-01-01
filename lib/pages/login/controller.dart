import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/dial_prefix.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/access.dart';
import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/application/qr_login.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/cookie_login.dart';
import 'package:pilinarafuture/http/login.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

typedef CheckPhone = Future<LoginAccount?> Function(
  PhoneCheck check,
  String? number,
  LoginChallenges challenges,
);

class LoginPageController extends ViewModel {
  LoginPageController({
    required this._vsync,
    required this._captcha,
    required this._checkPhone,
    required this._onLoggedIn,
    required this._chooseRoles,
    this._cookies = const CookieLogin(),
    this._save,
    this._hasMain,
  });
  final TickerProvider _vsync;
  final PresentCaptcha _captcha;
  final CheckPhone _checkPhone;
  final VoidCallback _onLoggedIn;
  final Future<void> Function() _chooseRoles;
  final CookieLogin _cookies;
  final Future<void> Function(LoginAccount)? _save;
  final bool Function()? _hasMain;

  final telTextController = TextEditingController();
  final usernameTextController = TextEditingController();
  final passwordTextController = TextEditingController();
  final smsCodeTextController = TextEditingController();
  final cookieTextController = TextEditingController();
  late final tabController = AppTabController(length: 4, vsync: _vsync);
  final country = signal(Login.dialPrefix.first);
  final _form = LoginAttempt();
  final _sms = SmsDelivery();
  final _saving = signal(false);
  bool _completed = false;
  int _tab = 0;
  bool get busy => _form.busy.value || _saving.value;
  ReadonlySignal<int> get smsSendCooldown => _sms.cooldown;
  Phone get _phone =>
      (prefix: country.peek().countryId, number: telTextController.text);

  late final qr = QrLogin(
    issue: LoginHttp.getHDcode,
    poll: LoginHttp.codePoll,
    accept: (account) => complete(account, propagate: true),
  );

  late final _challenges = LoginChallenges(
    register: LoginHttp.preCapture,
    present: _captcha,
    unavailable: PlatformUtils.isIOS
        ? LoginHttp.isGeetestConfigUnavailable
        : null,
  );

  @override
  void initialize() {
    super.initialize();
    tabController.addListener(_handleTabChange);
    for (final controller in [
      usernameTextController,
      passwordTextController,
      telTextController,
      cookieTextController,
    ]) {
      var last = controller.text;
      controller.addListener(() {
        if (controller.text == last) return;
        last = controller.text;
        _form.invalidate();
      });
    }
  }

  @override
  void release() {
    _form.invalidate();
    tabController
      ..removeListener(_handleTabChange)
      ..dispose();
    qr.dispose();
    _sms.dispose();
    telTextController.dispose();
    usernameTextController.dispose();
    passwordTextController.dispose();
    smsCodeTextController.dispose();
    cookieTextController.dispose();
    super.release();
  }

  void _handleTabChange() {
    if (_tab == tabController.index) return;
    _tab = tabController.index;
    _form.invalidate();
    qr.setVisible(_tab == 2);
  }

  void selectCountry(({String cname, int id, int countryId}) item) {
    if (country.peek() == item) return;
    country.value = item;
    _form.invalidate();
  }

  Future<void> _submit(Future<void> Function(IsCurrent active) submit) {
    if (disposed || _completed || _saving.peek()) return Future.value();
    return _form.run(submit, onError: showLoginFailure);
  }

  Future<void> loginByCookie() => _submit((active) async {
    final text = cookieTextController.text;
    if (text.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_030933f9'));
      return;
    }
    final result = await _cookies.verify(CookieLogin.parse(text));
    if (!active()) return;
    if (result case Success(:final response)) {
      await complete(response);
    } else if (result case Failure(:final kind)) {
      SmartDialog.showToast(
        kind == FailureKind.network || kind == FailureKind.timeout
            ? tr('pages.login.controller.requesterrortoast_24ca4b1c')
            : tr('pages.login.controller.invalidtoast_48d57ba4'),
      );
    }
  });

  Future<void> loginByPassword() => _submit((active) async {
    final username = usernameTextController.text;
    final password = passwordTextController.text;
    if (username.isEmpty || password.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_d34e3bd4'));
      return;
    }
    final result = await _challenges.submit<PasswordResult>(
      current: active,
      refreshable: false,
      request: (proof) async {
        final key = (await LoginHttp.getWebKey()).data;
        if (!active()) return const Failure(null, kind: FailureKind.cancelled);
        return LoginHttp.loginByPwd(
          username: username,
          password: password,
          key: key.key,
          salt: key.hash,
          geeValidate: proof?.validate,
          geeSeccode: proof?.seccode,
          geeChallenge: proof?.challenge,
          recaptchaToken: proof?.token,
        );
      },
    );
    if (!active() || result == null) return;
    final LoginAccount? login;
    switch (result) {
      case SignedIn(:final account):
        login = account;
      case PhoneCheck():
        final info = (await LoginHttp.safeCenterGetInfo(tmpCode: result.token))
            .data;
        if (!active()) return;
        if (!info.supported) {
          SmartDialog.showToast(
            tr('pages.login.controller.showtoast_67b08286'),
          );
          return;
        }
        login = await _checkPhone(result, info.number, _challenges);
    }
    if (!active() || login == null) return;
    TextInput.finishAutofillContext();
    await complete(login);
  });

  Future<void> loginBySmsCode() => _submit((active) async {
    final phone = _phone;
    final code = smsCodeTextController.text;
    final captchaKey = _sms.keyFor(phone);
    if (phone.number.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_b26cdd37'));
      return;
    }
    if (captchaKey == null) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_19bc556a'));
      return;
    }
    if (code.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_db0b98dd'));
      return;
    }
    if (_sms.expired) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_fa17d917'));
      return;
    }
    final key = (await LoginHttp.getWebKey()).data;
    if (!active() || code != smsCodeTextController.text) return;
    final result = await LoginHttp.loginBySms(
      tel: phone.number,
      code: code,
      captchaKey: captchaKey,
      cid: phone.prefix,
      key: key.key,
    );
    if (active() && code == smsCodeTextController.text) {
      await complete(result.data);
    }
  });

  Future<void> sendSmsCode() => _submit((active) async {
    final phone = _phone;
    if (_sms.cooldown.peek() > 0) return;
    if (phone.number.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_b26cdd37'));
      return;
    }
    final key = await _challenges.submit<String>(
      current: active,
      refreshable: true,
      request: (proof) => LoginHttp.sendSmsCode(
        tel: phone.number,
        cid: phone.prefix,
        geeValidate: proof?.validate,
        geeSeccode: proof?.seccode,
        geeChallenge: proof?.challenge,
        recaptchaToken: proof?.token,
      ),
    );
    if (!active() || key == null) return;
    _sms.delivered(phone, key);
    SmartDialog.showToast(tr('pages.login.controller.showtoast_34c680fe'));
  });

  Future<void> complete(LoginAccount account, {bool propagate = false}) async {
    if (disposed || _completed || _saving.peek()) return;
    _saving.value = true;
    try {
      await (_save ?? accountActions.acceptLogin)(account);
      if (disposed) return;
      _completed = true;
      if (_hasMain?.call() ?? activeAccounts.main.isLogin) {
        SmartDialog.showToast(tr('pages.login.controller.showtoast_645b934d'));
      } else {
        SmartDialog.showToast(tr('pages.login.controller.showtoast_155e6725'));
        await _chooseRoles();
      }
      if (!disposed) _onLoggedIn();
    } catch (_) {
      if (!disposed) SmartDialog.showToast(tr('people.saveFailed'));
      if (propagate) rethrow;
    } finally {
      _saving.value = false;
    }
  }
}

void showLoginFailure(Failure failure) {
  if (failure.kind == FailureKind.cancelled) return;
  final message = switch (failure.kind) {
    FailureKind.unavailable => tr('pages.login.controller.showtoast_8edae208'),
    FailureKind.malformed => tr('http.response.invalid'),
    FailureKind.network || FailureKind.timeout => tr('http.response.unknown'),
    _ =>
      failure.errMsg ?? tr('pages.login.controller.requesterrortoast_e4343921'),
  };
  SmartDialog.showToast(message);
}
