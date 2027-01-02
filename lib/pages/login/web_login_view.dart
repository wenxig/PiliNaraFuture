import 'dart:collection';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;
import 'package:url_launcher/url_launcher.dart';

import 'package:pilinarafuture/common/widgets/browser_ready.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/data/cookie_login.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/web_cookies.dart';
import 'package:pilinarafuture/platform/webview.dart';
import 'package:pilinarafuture/state/signals.dart';

class WebLoginView extends StatefulWidget {
  const WebLoginView({
    super.key,
    required this.padding,
  });

  final EdgeInsets padding;

  @override
  State<WebLoginView> createState() => _WebLoginViewState();
}

class _WebLoginViewState extends State<WebLoginView>
    with WidgetsBindingObserver {
  static const _desktopUserAgent = BrowserUa.pcChrome;

  static final WebUri _loginUri = WebUri(
    'https://passport.bilibili.com/h5-app/passport/login',
  );

  static final UnmodifiableListView<UserScript> _desktopUserScripts =
      UnmodifiableListView([
        UserScript(
          source: _desktopFingerprintScript,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
          contentWorld: ContentWorld.PAGE,
        ),
      ]);

  static const _desktopFingerprintScript =
      '''
(() => {
  const define = (target, property, value) => {
    try {
      Object.defineProperty(target, property, {
        get: () => value,
        configurable: true,
      });
    } catch (_) {}
  };

  define(Navigator.prototype, 'userAgent', '$_desktopUserAgent');
  define(Navigator.prototype, 'appVersion', '5.0 (Windows NT 10.0; Win64; x64)');
  define(Navigator.prototype, 'platform', 'Win32');
  define(Navigator.prototype, 'vendor', 'Google Inc.');
  define(Navigator.prototype, 'maxTouchPoints', 0);
  define(Navigator.prototype, 'webdriver', false);
  define(Navigator.prototype, 'language', 'zh-CN');
  define(Navigator.prototype, 'languages', ['zh-CN', 'zh']);
  define(Navigator.prototype, 'userAgentData', {
    brands: [
      {brand: 'Chromium', version: '120'},
      {brand: 'Google Chrome', version: '120'},
      {brand: 'Not?A_Brand', version: '99'},
    ],
    mobile: false,
    platform: 'Windows',
    getHighEntropyValues: async (hints) => ({
      architecture: 'x86',
      bitness: '64',
      brands: [
        {brand: 'Chromium', version: '120'},
        {brand: 'Google Chrome', version: '120'},
        {brand: 'Not?A_Brand', version: '99'},
      ],
      fullVersionList: [
        {brand: 'Chromium', version: '120.0.0.0'},
        {brand: 'Google Chrome', version: '120.0.0.0'},
        {brand: 'Not?A_Brand', version: '99.0.0.0'},
      ],
      mobile: false,
      model: '',
      platform: 'Windows',
      platformVersion: '10.0.0',
      uaFullVersion: '120.0.0.0',
    }),
    toJSON() {
      return {
        brands: this.brands,
        mobile: false,
        platform: 'Windows',
      };
    },
  });

  define(window, 'ontouchstart', undefined);
})();
''';

  static const Set<String> _externalSchemes = {
    'mqqapi',
    'wtloginmqq',
    'weixin',
    'wechat',
    'sinaweibo',
  };

  final Signal<double> _progress = signal(0.0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _detectLoginStatus();
    }
  }

  bool _checking = false;
  bool _report = false;

  Future<void> _detectLoginStatus({bool showResultToast = false}) async {
    if (!mounted || !PlatformUtils.isAndroid) return;
    _report |= showResultToast;
    if (_checking) return;
    _checking = true;
    try {
      final cookies = await WebCookies.readLogin();
      if (!mounted) return;
      final result = await const CookieLogin().verify(cookies);
      if (!mounted) return;
      if (result case Success(:final response)) {
        finishRoute(context, response);
      } else if (_report) {
        SmartDialog.showToast(
          tr('pages.login.controller.invalidtoast_581c5bfa'),
        );
      }
    } catch (_) {
      if (mounted && _report) {
        SmartDialog.showToast(
          tr('pages.login.controller.requesterrortoast_e4343921'),
        );
      }
    } finally {
      _checking = false;
      _report = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!PlatformUtils.isAndroid) {
      return Center(
        child: Text(tr('pages.login.web_login_view.text_cdf79a15')),
      );
    }

    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              BrowserReady(
                builder: (context) => InAppWebView(
                  webViewEnvironment: webViewEnvironment,
                  initialUserScripts: _desktopUserScripts,
                  initialSettings: InAppWebViewSettings(
                    javaScriptEnabled: true,
                    domStorageEnabled: true,
                    databaseEnabled: true,
                    thirdPartyCookiesEnabled: true,
                    supportMultipleWindows: true,
                    javaScriptCanOpenWindowsAutomatically: true,
                    useShouldOverrideUrlLoading: true,
                    forceDark: ForceDark.AUTO,
                    algorithmicDarkeningAllowed: true,
                    mixedContentMode:
                        MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
                    userAgent: _desktopUserAgent,
                    useWideViewPort: true,
                    loadWithOverviewMode: true,
                    supportZoom: true,
                    builtInZoomControls: true,
                    displayZoomControls: false,
                    textZoom: 100,
                  ),
                  initialUrlRequest: URLRequest(url: _loginUri),
                  onProgressChanged: (_, progress) {
                    _progress.value = progress / 100;
                  },
                  onLoadStop: (_, _) {
                    _progress.value = 1;
                    _detectLoginStatus();
                  },
                  onUpdateVisitedHistory: (_, _, _) {
                    _detectLoginStatus();
                  },
                  onCreateWindow: (controller, createWindowAction) async {
                    final url = createWindowAction.request.url;
                    if (url != null) {
                      await controller.loadUrl(
                        urlRequest: URLRequest(url: url),
                      );
                    }
                    return true;
                  },
                  shouldOverrideUrlLoading: (_, navigationAction) async {
                    final uri = navigationAction.request.url;
                    if (uri == null) {
                      return NavigationActionPolicy.ALLOW;
                    }
                    if (_externalSchemes.contains(uri.scheme.toLowerCase())) {
                      await _openExternalUri(uri);
                      return NavigationActionPolicy.CANCEL;
                    }
                    return NavigationActionPolicy.ALLOW;
                  },
                ),
              ),
              SignalBuilder(
                builder: (_) => _progress.value < 1
                    ? LinearProgressIndicator(value: _progress.value)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, widget.padding.bottom),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _detectLoginStatus(showResultToast: true),
              icon: const Icon(Icons.verified_user_outlined),
              label: Text(tr('pages.login.web_login_view.text_c9807e89')),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _openExternalUri(WebUri uri) async {
    if (!mounted) {
      return;
    }
    final target = uri.uriValue;
    final open = await showAppDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.login.web_login_view.text_7a44fe4d')),
        content: Text(uri.toString()),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              tr('pages.login.web_login_view.text_2cd0f3be'),
              style: TextStyle(color: ColorScheme.of(context).outline),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(tr('pages.login.web_login_view.text_c771248e')),
          ),
        ],
      ),
    );
    if (!mounted || open != true) {
      return;
    }
    if (!await launchUrl(
      target,
      mode: LaunchMode.externalNonBrowserApplication,
    )) {
      await launchUrl(target, mode: LaunchMode.externalApplication);
    }
  }
}
