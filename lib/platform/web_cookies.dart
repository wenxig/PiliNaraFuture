import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_inappwebview/flutter_inappwebview.dart' as web;
import 'package:webview_platform_interface/webview_platform_interface.dart'
    show WebViewCookie;

import 'package:pilinarafuture/platform/browser_startup.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/webview.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/linux_cookie_manager.dart';

/// Native browsers share one cookie jar. A slow write from the previous
/// account must finish before the next write or logout can start.
abstract final class WebCookies {
  static Future<void> sync(
    Account account, {
    bool onDemand = false,
    bool startup = false,
  }) {
    if (kIsWeb || (PlatformUtils.isLinux && !onDemand)) return Future.value();
    return browserStartup.writeCookies(() => _write(account), startup: startup);
  }

  static Future<void> clear() => browserStartup.writeCookies(() async {
    if (kIsWeb) return;
    if (PlatformUtils.isLinux) {
      await LinuxCookieManager.deleteAllCookies();
    } else {
      await web.CookieManager.instance(webViewEnvironment: webViewEnvironment)
          .deleteAllCookies();
    }
  });

  static Future<Map<String, String>> readLogin() =>
      browserStartup.readCookies(() async {
        final manager = web.CookieManager.instance(
          webViewEnvironment: webViewEnvironment,
        );
        final result = <String, String>{};
        for (final url in const [
          'https://www.bilibili.com',
          'https://passport.bilibili.com',
          'https://api.bilibili.com',
        ]) {
          for (final cookie in await manager.getCookies(url: web.WebUri(url))) {
            final value = cookie.value?.toString() ?? '';
            if (value.isNotEmpty) result[cookie.name] = value;
          }
        }
        return result;
      });

  static Future<void> _write(Account account) async {
    final cookies = account.cookieJar.toList();
    if (PlatformUtils.isLinux) {
      final manager = LinuxCookieManager.manager;
      await Future.wait(
        cookies.map(
          (cookie) => manager.setCookie(
            WebViewCookie(
              name: cookie.name,
              value: cookie.value,
              domain: '.bilibili.com',
              path: '/',
              isSecure: cookie.secure,
              isHttpOnly: cookie.httpOnly,
            ),
          ),
        ),
      );
      return;
    }
    final webManager = web.CookieManager.instance(
      webViewEnvironment: webViewEnvironment,
    );
    await Future.wait(
      cookies.map(
        (cookie) => webManager.setCookie(
          url: web.WebUri('https://www.bilibili.com/'),
          name: cookie.name,
          value: cookie.value,
          path: cookie.path ?? '/',
          domain: '.bilibili.com',
          isSecure: cookie.secure,
          isHttpOnly: cookie.httpOnly,
        ),
      ),
    );
  }
}
