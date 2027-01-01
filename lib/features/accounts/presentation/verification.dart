import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/access.dart';
import 'package:pilinarafuture/features/accounts/application/verification.dart';
import 'package:pilinarafuture/features/accounts/presentation/verification_dialog.dart';
import 'package:pilinarafuture/http/validate.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/login/captcha_config.dart';

/// Native and embedded challenges must provide the same complete proof. Keep
/// the registration token from our request, never from a browser callback.
Future<CaptchaProof?> presentChallenge(
  BuildContext context,
  LoginCaptcha registration, {
  bool notifySuccess = false,
  Future<Map<String, dynamic>?> Function(BuildContext, String, String) prompt =
      GeetestWebviewDialog.geetest,
}) async {
  Map<String, dynamic>? result;
  try {
    result = await prompt(context, registration.gt, registration.challenge);
  } catch (_) {
    if (context.mounted) {
      SmartDialog.showToast(tr('pages.login.controller.showtoast_30a3b20e'));
    }
    return null;
  }
  if (!context.mounted || result == null) return null;
  final proof = parseProof(registration, result);
  if (proof == null) {
    SmartDialog.showToast(tr('pages.login.controller.showtoast_75e221c9'));
  } else if (notifySuccess) {
    SmartDialog.showToast(tr('pages.login.controller.showtoast_498b04f0'));
  }
  return proof;
}

Future<void> validateVoucher(
  BuildContext context,
  String voucher,
  ValueChanged<String> onSuccess, {
  VoucherRegistration register = ValidateHttp.gaiaVgateRegister,
  VoucherValidation validate = ValidateHttp.gaiaVgateValidate,
  PresentCaptcha? prompt,
}) async {
  final result = await verifyVoucher(
    voucher,
    current: () => context.mounted,
    register: register,
    validate: validate,
    present: prompt ?? (session) => presentChallenge(context, session),
  );
  if (!context.mounted || result == null) return;
  switch (result) {
    case Success(:final response):
      onSuccess(response);
    case Failure(kind: FailureKind.malformed):
      SmartDialog.showToast(tr('utils.request_utils.showtoast_5f02d6ee'));
    default:
      result.toast();
  }
}
