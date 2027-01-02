import 'package:pilinarafuture/http/network_proxy.dart';

import 'dart:convert';

import 'package:pilinarafuture/utils/rules/rule_model.dart';
import 'package:dio/dio.dart';

/// 规则引擎专用 HTTP 层。
///
/// **独立 Dio 实例**，不复用项目的 biliHttp.api —— 后者会注入 B 站
/// 拦截器 / WBI 签名 / 账号 Cookie，规则请求是任意第三方域名，
/// 必须完全隔离，也绝不把 B 站登录态发给规则站点。
class RuleReply {
  const RuleReply(this.text, this.json);
  final String text;
  final dynamic json;
}

abstract final class RuleHttp {
  static const String defaultUa =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

  static final Dio _dio = createApiClient(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 25),
      followRedirects: true,
      validateStatus: (s) => s != null && s < 400,
    ),
  );

  /// 相对链接补齐（baseURL / 根路径 / 协议相对）。
  static String abs(String baseURL, String url) {
    final u = url.trim();
    if (u.isEmpty) return '';
    if (u.startsWith('http://') || u.startsWith('https://')) return u;
    if (u.startsWith('//')) return 'https:$u';
    final b = Uri.tryParse(baseURL);
    if (b == null || b.host.isEmpty) return u;
    final origin = '${b.scheme}://${b.host}${b.hasPort ? ':${b.port}' : ''}';
    if (u.startsWith('/')) return '$origin$u';
    return baseURL.endsWith('/') ? '$baseURL$u' : '$baseURL/$u';
  }

  static Future<RuleReply> fetch({
    required AnimeRule rule,
    required String urlTemplate,
    required String keyword,
    bool usePost = false,
  }) async {
    var url = urlTemplate.replaceAll('@keyword', Uri.encodeComponent(keyword));
    url = abs(rule.baseURL, url);
    final headers = <String, dynamic>{
      'User-Agent': rule.userAgent.isEmpty ? defaultUa : rule.userAgent,
      'Accept': 'text/html,application/json,*/*',
      if (rule.referer.isNotEmpty) 'Referer': rule.referer,
    };
    final opts = Options(
      headers: headers,
      responseType: ResponseType.plain,
    );

    final Response<dynamic> resp;
    if (usePost) {
      final uri = Uri.parse(url);
      final postUrl = uri.replace(query: '').toString();
      final form = Map<String, dynamic>.from(uri.queryParameters);
      resp = await _dio.post<dynamic>(
        postUrl,
        data: form,
        options: Options(
          headers: headers,
          responseType: ResponseType.plain,
          contentType: Headers.formUrlEncodedContentType,
        ),
      );
    } else {
      resp = await _dio.get<dynamic>(url, options: opts);
    }

    final text = resp.data is String
        ? resp.data as String
        : (resp.data ?? '').toString();
    dynamic decoded;
    try {
      decoded = jsonDecode(text);
    } catch (_) {}
    return RuleReply(text, decoded);
  }
}
