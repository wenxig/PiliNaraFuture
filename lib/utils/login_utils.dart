import 'package:webview_platform_interface/webview_platform_interface.dart'
    show WebViewCookie;
import 'package:pilinarafuture/services/danmaku/download_queue.dart';

import 'dart:async' show FutureOr;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:pilinarafuture/utils/platform_utils.dart';

import 'package:pilinarafuture/main.dart' show webViewEnvironment;
import 'package:pilinarafuture/services/account_service.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/linux_cookie_manager.dart';
import 'package:pilinarafuture/utils/request_utils.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart' show Digest;
import 'package:flutter_inappwebview/flutter_inappwebview.dart' as web;
import 'package:get/get.dart';

abstract final class LoginUtils {
  static FutureOr setWebCookie([Account? account]) {
    // Linux initializes its cookie store on demand in the browser.
    if (kIsWeb || (PlatformUtils.isLinux && account == null)) return null;
    final cookies = (account ?? Accounts.main).cookieJar.toList();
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
      GStorage.userInfo.delete('userInfoCache'),
    ]);
  }

  static String generateBuvid() {
    final md5Str = Digest(
      List.generate(16, (_) => Utils.random.nextInt(256)),
    ).toString().toUpperCase();
    return 'XY${md5Str[2]}${md5Str[12]}${md5Str[22]}$md5Str';
  }

  // static String getUUID() {
  //   return const Uuid().v4().replaceAll('-', '');
  // }

  // static String generateBuvid() {
  //   String uuid = getUUID() + getUUID();
  //   return 'XY${uuid.substring(0, 35).toUpperCase()}';
  // }

  static String genDeviceId() {
    // https://github.com/bilive/bilive_client/blob/2873de0532c54832f5464a4c57325ad9af8b8698/bilive/lib/app_client.ts#L62
    final time = DateTime.now();

    final List<int> bytes = [
      ...Iterable.generate(16, (_) => Utils.random.nextInt(256)),
      _dec2bcd(time.year ~/ 100),
      _dec2bcd(time.year % 100),
      _dec2bcd(time.month),
      _dec2bcd(time.day),
      _dec2bcd(time.hour),
      _dec2bcd(time.minute),
      _dec2bcd(time.second),
      ...Iterable.generate(8, (_) => Utils.random.nextInt(256)),
    ];
    final check = (bytes.sum & 0xFF).toRadixString(16).padLeft(2, '0');

    return Digest(bytes).toString() + check;
  }

  static int _dec2bcd(int dec) {
    assert(0 <= dec && dec < 100);
    return ((dec ~/ 10) << 4) | (dec % 10);
  }
}
