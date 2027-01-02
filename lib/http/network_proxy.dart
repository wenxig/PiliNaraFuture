import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart'
    show ProxyController, ProxyRule, ProxySettings, WebUri, WebViewFeature;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:pilinarafuture/http/socks_bridge.dart';
import 'package:pilinarafuture/platform/browser_startup.dart';
import 'package:pilinarafuture/settings/settings.dart';

enum ProxyMode { direct, system, custom }

// dio_http2_adapter builds the CONNECT authorization header directly from
// userInfo. Decode only for that adapter, keeping the URI escaped elsewhere.
final class _TunnelEndpoint extends WebUri {
  _TunnelEndpoint(super.uri) : super.uri();

  @override
  String get userInfo => Uri.decodeComponent(super.userInfo);
}

/// A snapshot shared by the API pools, independent clients and native players.
class ProxyPolicy {
  const ProxyPolicy({
    this.mode = ProxyMode.system,
    this.all = false,
    this.http,
    this.https,
    this.bypass = const [],
  });

  final ProxyMode mode;
  final bool all;
  final Uri? http;
  final Uri? https;
  final List<String> bypass;

  static Uri? endpoint(
    String host,
    String port, [
    String username = '',
    String password = '',
    String protocol = 'http',
  ]) {
    if (protocol != 'http' && protocol != 'socks5') return null;
    if (protocol == 'socks5' &&
        (utf8.encode(username).length > 255 ||
            utf8.encode(password).length > 255)) {
      return null;
    }
    host = host.trim();
    final number = int.tryParse(port.trim(), radix: 10);
    if (number == null || number < 1 || number > 65535) return null;
    if (host.startsWith('[') && host.endsWith(']')) {
      host = host.substring(1, host.length - 1);
      if (!host.contains(':')) return null;
    }
    if (InternetAddress.tryParse(host) == null &&
        (RegExp(r'^[0-9.]+$').hasMatch(host) ||
            !RegExp(r'^[a-zA-Z0-9_-]+(\.[a-zA-Z0-9_-]+)*$').hasMatch(host))) {
      return null;
    }
    if (username.isEmpty != password.isEmpty ||
        username.contains(':') ||
        RegExp(r'[;\r\n]').hasMatch('$username$password') ||
        password.trim() != password) {
      return null;
    }
    final auth = username.isEmpty
        ? ''
        : '${Uri.encodeComponent(username)}:${Uri.encodeComponent(password)}';
    return Uri(scheme: protocol, host: host, port: number, userInfo: auth);
  }

  static List<String> exclusions(String text) => text
      .toLowerCase()
      .split(RegExp(r'[,;\s]+'))
      .where((e) => e.isNotEmpty)
      .toList();

  static bool _resourceHost(String host) =>
      const [
        'hdslb.com',
        'bilivideo.com',
        'bilivideo.cn',
        'bilivideo.net',
        'biliimg.com',
        'akamaized.net',
      ].any((domain) => host == domain || host.endsWith('.$domain')) ||
      host.startsWith('upos-');

  Uri? resolve(Uri target, {bool resource = false}) {
    if (mode == .direct ||
        target.host.isEmpty ||
        (!all && (resource || _resourceHost(target.host)))) {
      return null;
    }
    final host = target.host;
    if (host == 'localhost' ||
        host.endsWith('.localhost') ||
        InternetAddress.tryParse(host)?.isLoopback == true) {
      return null;
    }
    for (final pattern in bypass) {
      if (pattern == '<local>' && !host.contains('.') && !host.contains(':')) {
        return null;
      }
      final suffix = pattern.replaceFirst(RegExp(r'^\*?\.'), '');
      if (pattern == '*' || host == suffix || host.endsWith('.$suffix')) {
        return null;
      }
    }
    final proxy = target.scheme == 'https' || target.scheme == 'wss'
        ? https
        : http;
    if (mode == .custom && proxy == null) {
      throw StateError('自定义代理配置无效，请检查网络代理设置');
    }
    return proxy;
  }

  Uri? tunnel(Uri target) {
    final proxy = resolve(target);
    return proxy != null && proxy.userInfo.contains('%')
        ? _TunnelEndpoint(proxy)
        : proxy;
  }

  String directive(Uri target, {bool resource = false}) {
    final proxy = resolve(target, resource: resource);
    if (proxy == null) return 'DIRECT';
    final credentials = Uri.decodeComponent(proxy.userInfo);
    if (RegExp(r'[;\r\n]').hasMatch(credentials)) {
      throw const FormatException('代理认证信息无效');
    }
    final auth = credentials.isEmpty ? '' : '$credentials@';
    final host = proxy.host.contains(':') ? '[${proxy.host}]' : proxy.host;
    return 'PROXY $auth$host:${proxy.port}';
  }

  factory ProxyPolicy.system(Map<String, String> values, {required bool all}) {
    Uri? parse(String key) {
      var value = values[key]?.trim() ?? '';
      if (value.isEmpty) return null;
      if (!value.contains('://')) value = 'http://$value';
      final uri = Uri.tryParse(value);
      if (uri == null ||
          uri.scheme != 'http' ||
          uri.host.isEmpty ||
          uri.port < 1 ||
          uri.port > 65535) {
        return null;
      }
      return uri;
    }

    return ProxyPolicy(
      all: all,
      http: parse('http'),
      https: parse('https'),
      bypass: exclusions(values['bypass'] ?? ''),
    );
  }
}

abstract final class NetworkProxy {
  static const _channel = MethodChannel('PiliNaraFuture/networkProxy');
  static const _storage = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  static const _passwordKey = 'network.proxy.password';
  static ProxyPolicy current = const ProxyPolicy();
  static SocksBridge? _bridge;
  static Uri? get _webViewProxy => _bridge?.upstream ?? current.http;
  static int _generation = 0;

  static Future<void> close() async {
    _generation++;
    final previous = _bridge;
    _bridge = null;
    current = const ProxyPolicy();
    await previous?.close();
  }

  static ProxyMode get mode =>
      !prefs.modified(K.networkProxyMode) && prefs.read(K.enableSystemProxy)
      ? .custom
      : switch (prefs.read(K.networkProxyMode)) {
          'direct' => .direct,
          'custom' => .custom,
          _ => .system,
        };

  // Bind saved credentials to their original endpoint. Importing another
  // device's proxy address must never forward the local password to it.
  static Future<String> password(
    String host,
    String port,
    String username,
  ) async {
    if (username.isEmpty) return '';
    final stored = await _storage.read(key: _passwordKey);
    if (stored == null) return '';
    final data = jsonDecode(stored);
    if (data case [final h, final p, final u, final String secret]
        when h == host && p == port && u == username) {
      return secret;
    }
    return '';
  }

  static Future<void> savePassword(
    String host,
    String port,
    String user,
    String secret,
  ) async {
    if (secret.isNotEmpty) {
      await _storage.write(
        key: _passwordKey,
        value: jsonEncode([host, port, user, secret]),
      );
    } else if (prefs.read(K.proxyUsername).isNotEmpty) {
      await _storage.delete(key: _passwordKey);
    }
  }

  static Future<void> refresh() async {
    final generation = ++_generation;
    final all = prefs.read(K.proxyAll);
    final selected = mode;
    ProxyPolicy policy;
    SocksBridge? bridge;
    if (selected == .system) {
      policy = ProxyPolicy.system(await _systemSettings(), all: all);
    } else if (selected == .custom) {
      Uri? proxy;
      try {
        final host = prefs.read(K.systemProxyHost);
        final port = prefs.read(K.systemProxyPort);
        final user = prefs.read(K.proxyUsername);
        proxy = ProxyPolicy.endpoint(
          host,
          port,
          user,
          await password(host, port, user),
          prefs.read(K.proxyProtocol),
        );
        if (proxy != null && proxy.scheme == 'socks5') {
          final upstream = proxy;
          proxy = null;
          bridge = _bridge?.upstream == upstream
              ? _bridge!
              : await SocksBridge.start(upstream);
          proxy = bridge.endpoint;
        }
      } catch (_) {
        // An unavailable keychain must not turn a custom proxy into DIRECT.
      }
      policy = ProxyPolicy(
        mode: selected,
        all: all,
        http: proxy,
        https: proxy,
        bypass: ProxyPolicy.exclusions(prefs.read(K.proxyBypass)),
      );
    } else {
      policy = const ProxyPolicy(mode: .direct);
    }
    if (generation != _generation) {
      if (bridge != _bridge) await bridge?.close();
      return;
    }
    final previous = _bridge;
    _bridge = bridge;
    if (previous != bridge) previous?.close();
    current = policy;
    if (Platform.isAndroid) {
      final endpoint = policy.all ? _webViewProxy : null;
      await browserStartup.configureProxy(
        () => _applyAndroidWebView(policy, endpoint),
      );
    } else if (Platform.isIOS || Platform.isMacOS || Platform.isLinux) {
      final proxy = policy.mode == .custom && all ? _webViewProxy : null;
      final auth = proxy?.userInfo.split(':');
      try {
        await _channel.invokeMethod<void>('webView', {
          'system': policy.mode == .system && all,
          if (proxy != null) ...{
            'scheme': proxy.scheme,
            'host': proxy.host,
            'port': proxy.port,
            if (Platform.isLinux) 'url': proxy.toString(),
            if (auth != null && auth.length == 2) ...{
              'username': Uri.decodeComponent(auth.first),
              'password': Uri.decodeComponent(auth.last),
            },
            'bypass': ['localhost', '127.0.0.1', '::1', ...policy.bypass],
          },
        });
      } on MissingPluginException {
        // Tests and background engines may have no native WebView.
      } on PlatformException {
        // The Dart network clients still use the selected policy.
      }
    }
  }

  static Future<void> _applyAndroidWebView(
    ProxyPolicy policy,
    Uri? proxy,
  ) async {
    try {
      if (!await WebViewFeature.isFeatureSupported(
        WebViewFeature.PROXY_OVERRIDE,
      )) {
        return;
      }
      final controller = ProxyController.instance();
      if (policy.all && policy.mode == .system) {
        await controller.clearProxyOverride();
      } else {
        await controller.setProxyOverride(
          settings: ProxySettings(
            proxyRules: [
              if (proxy != null)
                ProxyRule(url: proxy.replace(userInfo: '').toString()),
            ],
            directs: [if (proxy == null) '*'],
            bypassRules: policy.bypass,
          ),
        );
      }
    } on PlatformException {
      // Some OEM WebViews do not implement proxy overrides.
    } on MissingPluginException {
      // No WebView in a headless Flutter engine.
    }
  }

  static String? get windowsBrowserArguments {
    if (!current.all) return '--no-proxy-server';
    if (current.mode == .system) return null;
    final proxy = _webViewProxy?.replace(userInfo: '');
    if (proxy == null) return null;
    final bypass = current.bypass.where(
      (s) => RegExp(r'^[a-z0-9.*:_-]+$').hasMatch(s),
    );
    return '--proxy-server=$proxy --proxy-bypass-list=${bypass.join(';')}';
  }

  static Future<Map<String, String>> _systemSettings() async {
    final env = Platform.environment;
    final values = {
      'http': env['http_proxy'] ?? env['HTTP_PROXY'] ?? '',
      'https': env['https_proxy'] ?? env['HTTPS_PROXY'] ?? '',
      'bypass': env['no_proxy'] ?? env['NO_PROXY'] ?? '',
    };
    if (!Platform.isLinux ||
        (values['http']!.isEmpty && values['https']!.isEmpty)) {
      try {
        final native = await _channel.invokeMapMethod<String, String>('read');
        if (native != null && native.isNotEmpty) return native;
      } on MissingPluginException {
        // Headless engines may not have a platform bridge.
      } on PlatformException {
        // Fall back to the process environment.
      }
    }
    return values;
  }

  static HttpClient apiClient() =>
      HttpClient()..findProxy = (uri) => current.directive(uri);

  static Map<String, String> mediaOptions(String url) {
    if (kIsWeb || !current.all) return const {};
    final uri = Uri.tryParse(url);
    if (uri == null || !['http', 'https'].contains(uri.scheme)) return const {};
    final proxy = current.resolve(uri, resource: true);
    return {
      if (proxy != null) 'http-proxy': proxy.toString().replaceAll(',', '%2C'),
    };
  }
}

/// Images, CDN probes, downloads, WebSockets and media transports use the
/// default client. Only API clients opt into the narrower routing policy.
class ResourceHttpOverrides extends HttpOverrides {
  ResourceHttpOverrides({this.allowBadCertificates = false});
  final bool allowBadCertificates;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context)
      ..findProxy = (uri) =>
          NetworkProxy.current.directive(uri, resource: true);
    if (allowBadCertificates) {
      client.badCertificateCallback = (cert, host, port) => true;
    }
    return client;
  }
}

Dio createApiClient([BaseOptions? options]) {
  final dio = Dio(options);
  if (!kIsWeb) {
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: NetworkProxy.apiClient,
    );
  }
  return dio;
}
