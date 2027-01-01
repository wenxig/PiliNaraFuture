import 'dart:io';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/transport/origin.dart';
import 'package:pilinarafuture/http/transport/replay.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/app_sign.dart';

final _setCookieReg = RegExp(r',(?=\s*[^\s,;=]+=)');

typedef _SuppliedCookie = ({String origin, String? header});

/// Select an account once, even across a retry or a settings change. This
/// interceptor neither chooses the active account nor owns its persistence.
final class AccountManager extends Interceptor {
  AccountManager({
    required this.resolve,
    required this.persist,
    this.onCookieFailure,
  });

  final Account Function(String path) resolve;
  final Future<void> Function(Account) persist;
  final void Function()? onCookieFailure;
  static const _supplied = 'bili.suppliedCookie';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final uri = options.uri;
      final destination = AccountDestination.of(uri);
      if (destination == AccountDestination.anonymous) {
        options.extra['account'] = const NoAccount();
        options.extra.remove(_supplied);
        return handler.next(options);
      }
      final identity = options.extra['account'] ??= resolve(options.path);
      if (identity is NoAccount) return handler.next(options);
      final account = identity as Account;
      ReplayPolicy.manageRedirects(options);
      if (!account.isLogin && options.path == Api.heartBeat) {
        return handler.reject(
          DioException.requestCancelled(requestOptions: options, reason: null),
          true,
        );
      }

      if (destination == AccountDestination.app &&
          options.responseType == ResponseType.bytes) {
        options.headers.addAll(account.grpcHeaders);
      } else {
        options.headers
          ..addAll(account.headers)
          ..['referer'] ??= HttpString.baseUrl;
        if (destination == AccountDestination.app) {
          _sign(options, account);
        } else {
          await _attachCookies(options, uri, account);
        }
      }
      handler.next(options);
    } catch (error, stack) {
      handler.reject(
        DioException(requestOptions: options, error: error, stackTrace: stack),
        true,
      );
    }
  }

  static void _sign(RequestOptions options, Account account) {
    final form = options.method == 'POST' && options.data is Map;
    final original = form ? options.data as Map : options.queryParameters;
    if (original.isEmpty) return;
    final params = Map<String, dynamic>.from(original);
    final key = account.accessKey;
    if (key != null && key.isNotEmpty) params['access_key'] = key;
    AppSign.appSign(params..remove('sign'));
    if (form) {
      options.data = params;
    } else {
      options.queryParameters = params;
    }
  }

  static Future<void> _attachCookies(
    RequestOptions options,
    Uri uri,
    Account account,
  ) async {
    // Rebuild jar cookies on retry. Only a header explicitly supplied by the
    // endpoint may survive a second pass and only for the original origin.
    final previous = options.extra[_supplied] as _SuppliedCookie?;
    final supplied = previous?.origin == uri.origin
        ? previous!
        : (
            origin: uri.origin,
            header: options.headers[HttpHeaders.cookieHeader] as String?,
          );
    options.extra[_supplied] = supplied;
    final cookies = await account.cookieJar.loadForRequest(uri);
    cookies.sort(
      (a, b) => (b.path?.length ?? 0).compareTo(a.path?.length ?? 0),
    );
    options.headers[HttpHeaders.cookieHeader] = [
      if (supplied.header case final header? when header.isNotEmpty) header,
      for (final cookie in cookies) '${cookie.name}=${cookie.value}',
    ].join('; ');
  }

  @override
  Future<void> onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    await _saveCookies(response);
    handler.next(response);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    if (err.response case final response?) await _saveCookies(response);
    handler.next(err);
  }

  Future<void> _saveCookies(Response<dynamic> response) async {
    final setCookies = response.headers[HttpHeaders.setCookieHeader];
    if (setCookies == null || setCookies.isEmpty) return;
    final options = response.requestOptions;
    final account = options.extra['account'];
    if (account is! Account) return;

    try {
      final uri = options.uri.resolveUri(response.realUri);
      if (AccountDestination.of(options.uri) != AccountDestination.web ||
          AccountDestination.of(uri) != AccountDestination.web) {
        return;
      }
      final cookies = <Cookie>[];
      for (final line in setCookies) {
        for (final value in line.split(_setCookieReg)) {
          if (value.trim().isEmpty) continue;
          try {
            final cookie = Cookie.fromSetCookieValue(value.trim());
            final domain = cookie.domain?.toLowerCase().replaceFirst(
              RegExp(r'^\.'),
              '',
            );
            if (domain == null ||
                (AccountDestination.isBiliDomain(domain) &&
                    (uri.host == domain || uri.host.endsWith('.$domain')))) {
              cookies.add(cookie);
            }
          } on FormatException {
            onCookieFailure?.call();
          } on ArgumentError {
            onCookieFailure?.call();
          }
        }
      }
      if (cookies.isEmpty) return;
      // A Location is not an issuer. Never copy Set-Cookie to its target.
      await account.cookieJar.saveFromResponse(uri, cookies);
      await persist(account);
    } catch (_) {
      // Preserve the actual business/transport result on persistence failure.
      onCookieFailure?.call();
    }
  }
}
