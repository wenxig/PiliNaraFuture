import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/access.dart';
import 'package:pilinarafuture/models/login/captcha_config.dart';

typedef VoucherRegistration =
    Future<LoadingState<Map<String, dynamic>?>> Function(
      String voucher,
    );
typedef VoucherValidation =
    Future<LoadingState<Map<String, dynamic>?>> Function({
      required String challenge,
      required String seccode,
      required String token,
      required String validate,
    });

CaptchaProof? parseProof(LoginCaptcha registration, Object? data) {
  if (data
      case {
        'geetest_validate': final String validate,
        'geetest_seccode': final String seccode,
        'geetest_challenge': final String challenge,
      }
      when validate.isNotEmpty && seccode.isNotEmpty && challenge.isNotEmpty) {
    return (
      challenge: challenge,
      validate: validate,
      seccode: seccode,
      token: registration.token,
    );
  }
  return null;
}

/// Cancellation is terminal at every boundary, including the response to
/// validation. The caller owns the route and decides whether it is still active.
Future<LoadingState<String>?> verifyVoucher(
  String voucher, {
  required IsCurrent current,
  required VoucherRegistration register,
  required VoucherValidation validate,
  required PresentCaptcha present,
}) async {
  if (!current()) return null;
  final registration = await register(voucher);
  if (!current()) return null;
  if (registration case final Failure error) return error;
  if (registration.dataOrNull
      case {
        'token': final String token,
        'geetest': {'gt': final String gt, 'challenge': final String challenge},
      }
      when token.isNotEmpty && gt.isNotEmpty && challenge.isNotEmpty) {
    final proof = await present((gt: gt, challenge: challenge, token: token));
    if (!current() || proof == null || proof.token != token) return null;
    final result = await validate(
      challenge: proof.challenge,
      seccode: proof.seccode,
      validate: proof.validate,
      token: token,
    );
    if (!current()) return null;
    if (result case final Failure error) return error;
    if (result.dataOrNull case {'is_valid': 1, 'grisk_id': final String id}
        when id.isNotEmpty) {
      return Success(id);
    }
    return const Failure('invalid');
  }
  return const Failure(null, kind: FailureKind.malformed);
}
