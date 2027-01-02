import 'dart:io';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

/// Verification returns a candidate. Only the still-active login screen
/// can commit it, after the web sheet has closed with that result.
final class CookieLogin {
  const CookieLogin({this._check = _verify});
  final Future<LoadingState<void>> Function(String header) _check;

  static Future<LoadingState<void>> _verify(String header) async {
    final response = await biliHttp.get(
      Api.memberWebAccount,
      options: Options(
        headers: {'cookie': header},
        extra: {'account': AnonymousAccount()},
      ),
    );
    return response.acknowledge();
  }

  static Map<String, String> parse(String text) {
    final entries = <String, String>{};
    for (final item in text.split(';')) {
      try {
        final cookie = Cookie.fromSetCookieValue(item.trim());
        if (cookie.value.isNotEmpty) entries[cookie.name] = cookie.value;
      } on Exception {
        // A pasted browser header may contain a malformed optional item.
        continue;
      } on ArgumentError {
        continue;
      }
    }
    return entries;
  }

  Future<LoadingState<LoginAccount>> verify(Map<String, String> cookies) async {
    try {
      final account = LoginAccount(BiliCookieJar.fromJson(cookies), null, null);
      if (!account.isValid) {
        return const Failure(null, kind: FailureKind.malformed);
      }
      final header = cookies.entries
          .map((entry) => '${entry.key}=${entry.value}')
          .join('; ');
      final result = await _check(header);
      if (result case Failure(:final kind)) {
        return Failure(null, kind: kind);
      }
      return result.mapSuccess((_) => account);
    } catch (_) {
      return const Failure(null, kind: FailureKind.network);
    }
  }
}
