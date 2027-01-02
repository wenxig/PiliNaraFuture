import 'package:dio/dio.dart';

import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

abstract final class UrlUtils {
  // 302重定向路由截取
  static Future<String?> parseRedirectUrl(String url) async {
    String? redirectUrl;
    try {
      final response = await biliHttp.api.head<void>(
        url,
        options: Options(
          followRedirects: false,
          validateStatus: (status) => 200 <= status! && status < 400,
          extra: {'account': AnonymousAccount()},
        ),
      );
      redirectUrl = response.headers['location']?.firstOrNull;
      if (redirectUrl != null && !redirectUrl.startsWith('http')) {
        redirectUrl = Uri.parse(url).resolve(redirectUrl).toString();
      }
    } catch (_) {}
    return redirectUrl;
  }
}
