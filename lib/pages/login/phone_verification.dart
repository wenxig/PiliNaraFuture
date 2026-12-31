import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/accounts/application/access.dart';
import 'package:pilinarafuture/http/login.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/login/controller.dart';

/// The temporary ticket and SMS key expire with this dialog. No account is
/// written until the parent page receives the result and rechecks its attempt.
class PhoneVerification extends StatefulWidget {
  const PhoneVerification({
    super.key,
    required this.check,
    required this.number,
    required this.challenges,
  });
  final PhoneCheck check;
  final String? number;
  final LoginChallenges challenges;

  @override
  State<PhoneVerification> createState() => _PhoneVerificationState();
}

class _PhoneVerificationState extends State<PhoneVerification> {
  final _text = TextEditingController();
  final _request = LoginAttempt();
  String? _key;

  @override
  void dispose() {
    _request.invalidate();
    _text.dispose();
    super.dispose();
  }

  bool _active() => mounted && ModalRoute.isCurrentOf(context) == true;

  void _send() => _request.run((active) async {
    final proof = await widget.challenges.solve(
      null,
      refreshable: true,
      current: active,
    );
    if (!active() || !_active() || proof == null) return;
    final check = widget.check;
    final result = await LoginHttp.safeCenterSmsCode(
      tmpCode: check.token,
      geeChallenge: proof.challenge,
      geeSeccode: proof.seccode,
      geeValidate: proof.validate,
      recaptchaToken: proof.token,
      refererUrl: check.url,
    );
    if (!active() || !_active()) return;
    _key = result.data;
    SmartDialog.showToast(tr('pages.login.controller.showtoast_f376f468'));
  }, onError: showLoginFailure);

  void _verify() => _request.run((active) async {
    final code = _text.text;
    if (code.isEmpty) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_0f570300'));
      return;
    }
    final key = _key;
    if (key == null) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_19bc556a'));
      return;
    }
    final check = widget.check;
    final result = await LoginHttp.safeCenterSmsVerify(
      code: code,
      tmpCode: check.token,
      requestId: check.requestId,
      source: check.source,
      captchaKey: key,
      refererUrl: check.url,
    );
    if (!active() || !_active() || code != _text.text) return;
    final token = result.data;
    SmartDialog.showToast(tr('pages.login.controller.showtoast_e1f60909'));
    final login = await LoginHttp.oauth2AccessToken(code: token);
    if (!mounted || !active() || !_active()) return;
    finishRoute(context, login.data);
  }, onError: showLoginFailure);

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    titlePadding: const .only(left: 16, top: 18, right: 16, bottom: 12),
    contentPadding: const .symmetric(horizontal: 16),
    actionsPadding: const .symmetric(horizontal: 16, vertical: 12),
    title: Text(tr('pages.login.controller.text_48d54df7'), textAlign: .center),
    content: Column(
      mainAxisSize: .min,
      children: [
        Text(
          widget.number ?? tr('pages.login.controller.text_4588cfc1'),
          style: const TextStyle(fontSize: 18),
        ),
        TextField(
          style: const TextStyle(fontSize: 15),
          controller: _text,
          textAlign: .center,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: tr('pages.login.controller.hinttext_0f570300'),
            hintStyle: const TextStyle(fontSize: 15),
            suffixIcon: iconButton(
              icon: const Icon(Icons.clear),
              size: 32,
              onPressed: _text.clear,
            ),
            suffixIconConstraints: const BoxConstraints(
              maxHeight: 32,
              maxWidth: 32,
            ),
          ),
        ),
      ],
    ),
    actions: [
      SignalBuilder(
        builder: (_) => TextButton(
          onPressed: _request.busy.value ? null : _send,
          child: Text(tr('pages.login.controller.text_4656fed5')),
        ),
      ),
      TextButton(
        onPressed: () {
          _request.invalidate();
          finishRoute(context);
        },
        child: Text(
          tr('pages.login.controller.text_2cd0f3be'),
          style: TextStyle(color: ColorScheme.of(context).outline),
        ),
      ),
      SignalBuilder(
        builder: (_) => TextButton(
          onPressed: _request.busy.value ? null : _verify,
          child: Text(tr('pages.login.controller.text_36f33ada')),
        ),
      ),
    ],
  );
}
