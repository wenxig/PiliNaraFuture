import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/access.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models/login/captcha_config.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

/// Decode only the expected fields. Some existing login calls use a business
/// result to request a user challenge. Keep all other failures in the normal
/// transport path and never include the response body in diagnostics.
abstract final class LoginResponse {
  static String text(Object? value) {
    if (value is! String || value.isEmpty) throw const FormatException();
    return value;
  }

  static LoginAccount account(Map<String, dynamic> data) =>
      LoginAccount.fromSession(
        data['token_info'] as Map<Object?, Object?>,
        data['cookie_info']['cookies'] as List<dynamic>,
      );

  static LoginCaptcha? _registration(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    return parseLoginCaptcha(Uri.tryParse(raw)?.queryParameters);
  }

  static LoadingState<LoginStep<T>> _step<T>(
    Response<dynamic> response, {
    required String challenge,
    required LoginStep<T> Function(Map<String, dynamic>) decode,
    bool allowMissing = false,
  }) {
    final error = response.failure;
    if (error != null && error.code != -105) return error;
    return decodePayload<LoginStep<T>>(() {
      final data = response.data['data'];
      if (error != null) {
        final registration = _registration(
          data is Map ? data[challenge] : null,
        );
        if (!allowMissing && registration == null) {
          throw const FormatException();
        }
        return NeedsCaptcha(registration);
      }
      return decode(data as Map<String, dynamic>);
    });
  }

  static LoadingState<LoginStep<String>> sms(Response<dynamic> response) =>
      _step(
        response,
        challenge: 'recaptcha_url',
        allowMissing: true,
        decode: (data) {
          final url = data['recaptcha_url'];
          return url == ''
              ? Issued(text(data['captcha_key']))
              : NeedsCaptcha(_registration(url));
        },
      );

  static LoadingState<LoginStep<PasswordResult>> password(
    Response<dynamic> response,
  ) => _step(
    response,
    challenge: 'url',
    decode: (data) {
      if (data['status'] != 2) return Issued(SignedIn(account(data)));
      final url = text(data['url']);
      final args = Uri.parse(url).queryParameters;
      return Issued(
        PhoneCheck(
          token: text(args['tmp_token']),
          requestId: text(args['request_id']),
          source: text(args['source']),
          url: url,
        ),
      );
    },
  );
}
