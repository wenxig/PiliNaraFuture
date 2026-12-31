import 'package:webview_platform_interface/webview_platform_interface.dart'
    show WebViewCookie;
import 'package:pilinarafuture/services/danmaku/download_queue.dart';

import 'dart:async' show FutureOr;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:pilinarafuture/utils/platform_utils.dart';

import 'package:pilinarafuture/platform/webview.dart';
import 'package:pilinarafuture/services/account_service.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/linux_cookie_manager.dart';
import 'package:pilinarafuture/utils/request_utils.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart' as web;
import 'package:get/get.dart';

abstract final class LoginUtils {
  static FutureOr setWebCookie([Account? account]) {
    // Linux initializes its cookie store on demand in the browser.
    if (kIsWeb || (PlatformUtils.isLinux && account == null)) return null;
    final cookies = (account ?? activeAccounts.main).cookieJar.toList();
    if (PlatformUtils.isLinux) {
      final manager = LinuxCookieManager.manager;
      return Future.wait(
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
    }
    final webManager = web.CookieManager.instance(
      webViewEnvironment: webViewEnvironment,
    );
    return Future.wait(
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

  static Future<void> onLoginMain() async {
    DanmakuDownloadQueue.instance?.resumeAfterLogin();
    final service = Get.find<AccountService>()..syncMainAccount();
    setWebCookie();
    RequestUtils.syncHistoryStatus();
    await service.refreshProfile();
  }

  static Future<void> onLogoutMain() {
    Get.find<AccountService>().syncMainAccount();
    return Future.wait([
      if (kIsWeb)
        Future<void>.value()
      else if (PlatformUtils.isLinux)
        LinuxCookieManager.deleteAllCookies()
      else
        web.CookieManager.instance(
          webViewEnvironment: webViewEnvironment,
        ).deleteAllCookies(),
      localBoxes.userInfo.delete('userInfoCache'),
    ]);
  }
}
