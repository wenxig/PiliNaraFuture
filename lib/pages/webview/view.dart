import 'dart:async';
import 'dart:collection' show UnmodifiableListView;

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;
import 'package:webview_all_linux/webview_all_linux.dart';
import 'package:webview_platform_interface/webview_platform_interface.dart'
    hide WebResourceResponse;
import 'package:window_manager/window_manager.dart'
    show WindowEnteredFullScreenEvent, WindowExitedFullScreenEvent;

import 'package:pilinarafuture/common/widgets/route_aware_mixin.dart'
    show routeObserver;
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/webview_menu_type.dart';
import 'package:pilinarafuture/pages/webview/app_environment.dart';
import 'package:pilinarafuture/pages/webview/browser_controls.dart';
import 'package:pilinarafuture/pages/webview/session.dart';
import 'package:pilinarafuture/platform/desktop/window_controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/web_cookies.dart';
import 'package:pilinarafuture/platform/webview.dart';
import 'package:pilinarafuture/plugin/linux_webview.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/fullscreen.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/linux_cookie_manager.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

final _prefixRegex = RegExp(r'^(?!(https?://))\S+://', caseSensitive: false);

class WebviewPage extends StatefulWidget {
  const WebviewPage({
    super.key,
    required this.url,
    this.oid,
    this.title,
    this.standalone = false,
    this.uaType,
    this.inApp = false,
    this.off = false,
  });

  // note
  final int? oid;
  final String? title;
  final String url;
  final bool standalone;
  final String? uaType;
  final bool inApp;
  final bool off;

  @override
  State<WebviewPage> createState() => _WebviewPageState();
}

class _WebviewPageState extends State<WebviewPage> with RouteAware {
  late String _currentUrl;
  late final String userAgent;
  late final bool _appEnvironment;
  late final Signal<String> _title;
  final Signal<double> _progress = signal(1.0);
  bool _changedOrientation = false;
  bool _fullscreen = false;
  bool? _restoreFullscreen;
  int? _windowListener;

  void _applyFullscreen(bool enabled) {
    if (PlatformUtils.isMobile) {
      unawaited(enabled ? hideSystemBar() : showSystemBar());
    } else if (PlatformUtils.isDesktop) {
      WindowController.instance.window?.isFullScreen = enabled;
    }
  }

  Widget get _fullscreenButton => IconButton(
    tooltip: tr(
      _fullscreen
          ? 'pages.webview.view.exitFullscreen'
          : 'pages.webview.view.fullscreen',
    ),
    icon: Icon(
      _fullscreen ? Icons.fullscreen_exit : Icons.fullscreen,
      size: 24,
    ),
    onPressed: () {
      _restoreFullscreen ??= _fullscreen;
      setState(() => _fullscreen = !_fullscreen);
      _applyFullscreen(_fullscreen);
    },
  );

  Widget _orientationButton(BuildContext context) {
    final landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return IconButton(
      tooltip: tr(
        landscape
            ? 'pages.webview.view.portrait'
            : 'pages.webview.view.landscape',
      ),
      icon: Icon(
        landscape ? Icons.stay_current_portrait : Icons.stay_current_landscape,
      ),
      onPressed: () {
        _changedOrientation = true;
        if (landscape) {
          portraitUpMode();
        } else if (PlatformUtils.isIOS) {
          landscapeRightMode();
        } else {
          landscapeLeftMode();
        }
      },
    );
  }

  bool _ready = false;
  Future<void>? _checking;

  Future<void> _ensureLogin(Uri? uri) async {
    if (kIsWeb || !isBiliPage(uri) || !activeAccounts.main.isLogin) return;
    await (_checking ??= _syncLogin(uri!));
  }

  Future<void> _syncLogin(Uri uri) async {
    try {
      await _checkCookies(uri);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('WebView cookie sync failed: ${error.runtimeType}');
      }
    } finally {
      _checking = null;
    }
  }

  Future<void> _checkCookies(Uri uri) async {
    final account = activeAccounts.main;
    final page = PlatformUtils.isLinux
        ? {
            for (final c in await LinuxCookieManager.manager.getCookies(uri))
              c.name: c.value,
          }
        : {
            for (final c in await CookieManager.instance(
              webViewEnvironment: webViewEnvironment,
            ).getCookies(url: WebUri.uri(uri)))
              c.name: c.value.toString(),
          };
    if (mounted &&
        identical(account, activeAccounts.main) &&
        needsLoginCookies(account.cookieJar.toJson(), page)) {
      await WebCookies.sync(account, onDemand: true);
    }
  }

  InAppWebViewController? _webViewController;
  LinuxWebViewController? _linuxController;

  @override
  void initState() {
    super.initState();
    if (widget.standalone && PlatformUtils.isDesktop) {
      final window = WindowController.instance.window;
      _fullscreen = window?.isFullScreen ?? false;
      _windowListener = window?.addListener((event) {
        if (!mounted) return;
        if (event is WindowEnteredFullScreenEvent ||
            event is WindowExitedFullScreenEvent) {
          setState(
            () => _fullscreen = event is WindowEnteredFullScreenEvent,
          );
        }
      });
    } else if (PlatformUtils.isMobile) {
      _fullscreen = !showSystemBar_;
    }
    _currentUrl = widget.url.http2https;
    _title = signal(_currentUrl);
    _ensureLogin(Uri.tryParse(_currentUrl)).then((_) {
      if (mounted) setState(() => _ready = true);
    });
    _appEnvironment = widget.uaType != 'pc';
    userAgent = browserUserAgent(
      Uri.tryParse(_currentUrl),
      widget.uaType,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (PlatformUtils.isAndroid && route is PageRoute) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    if (_windowListener case final id?) {
      WindowController.instance.window?.removeListener(id);
    }
    if (_restoreFullscreen case final previous? when previous != _fullscreen) {
      _applyFullscreen(previous);
    }
    if (_changedOrientation) {
      unawaited(Pref.horizontalScreen ? fullMode() : portraitUpMode());
    }
    if (PlatformUtils.isAndroid) routeObserver.unsubscribe(this);
    _linuxController = null;
    _webViewController = null;
    super.dispose();
  }

  bool _isPop = false;
  @override
  void didPop() {
    setState(() {
      _webViewController = null;
      _isPop = true;
    });
    super.didPop();
  }

  List<Widget> get _actions {
    return [
      StaticPopupMenuButton<WebviewMenuItem>(
        onSelected: _handleMenuItem,
        itemBuilder: (context) => <PopupMenuEntry<WebviewMenuItem>>[
          ...WebviewMenuItem.values
              .take(WebviewMenuItem.values.length - 1)
              .map(
                (item) => PopupMenuItem(value: item, child: Text(item.title)),
              ),
          const PopupMenuDivider(),
          PopupMenuItem(
            value: WebviewMenuItem.goBack,
            child: Text(
              WebviewMenuItem.goBack.title,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        ],
      ),
    ];
  }

  List<Widget> get _linuxActions => [
    _LinuxContextMenuButton(onSelected: _handleMenuItem),
  ];

  Future<void> _handleMenuItem(WebviewMenuItem item) async {
    switch (item) {
      case WebviewMenuItem.refresh:
        if (PlatformUtils.isLinux) {
          _linuxController?.reload();
        } else {
          _webViewController?.reload();
        }
        break;
      case WebviewMenuItem.copy:
        if (PlatformUtils.isLinux) {
          Utils.copyText(_currentUrl);
        } else {
          WebUri? uri = await _webViewController?.getUrl();
          if (uri != null) {
            Utils.copyText(uri.toString());
          }
        }
        break;
      case WebviewMenuItem.openInBrowser:
        if (PlatformUtils.isLinux) {
          LinkOpener.open(_currentUrl);
        } else {
          WebUri? uri = await _webViewController?.getUrl();
          if (uri != null) {
            LinkOpener.open(uri.toString());
          }
        }
        break;
      case WebviewMenuItem.clearCache:
        try {
          if (PlatformUtils.isLinux) {
            await LinuxCookieManager.clearAllWebsiteData();
            _linuxController?.reload();
            SmartDialog.showToast(
              tr('pages.webview.view.showtoast_ca7945f0'),
              alignment: Alignment.topCenter,
            );
          } else {
            await InAppWebViewController.clearAllCache();
            await _webViewController?.clearHistory();
            SmartDialog.showToast(tr('pages.webview.view.showtoast_e2a3ff5b'));
          }
        } catch (e) {
          SmartDialog.showToast(e.toString());
        }
        break;
      case WebviewMenuItem.goBack:
        if (PlatformUtils.isLinux) {
          _linuxController?.goBack();
        } else {
          if (await _webViewController?.canGoBack() == true) {
            _webViewController?.goBack();
          } else if (mounted) {
            finishRoute(context);
          }
        }
        break;
      case WebviewMenuItem.resetCookie:
        if (PlatformUtils.isLinux) {
          await WebCookies.sync(activeAccounts.main, onDemand: true);
          _linuxController?.reload();
          SmartDialog.showToast(
            tr('pages.webview.view.showtoast_de0f2e21'),
            alignment: Alignment.topCenter,
          );
        } else {
          await WebCookies.sync(activeAccounts.main, onDemand: true);
          SmartDialog.showToast(tr('pages.webview.view.showtoast_99d694de'));
        }
        break;
    }
  }

  List<WebViewUserScript> _getLinuxUserScripts() {
    return [
      if (_appEnvironment) const WebViewUserScript(source: biliAppEnvironment),
      if (_currentUrl.startsWith('https://www.bilibili.com/h5/note-app'))
        const WebViewUserScript(
          source: """
document.addEventListener('click', function(e) {
  var finishBtn = e.target && e.target.closest ? e.target.closest('.finish-btn') : null;
  if (finishBtn) {
    window.PiliNaraFuture.postMessage('finishButtonClicked');
    return;
  }
  var infoBar = e.target && e.target.closest ? e.target.closest('.info-bar') : null;
  if (infoBar) {
    window.PiliNaraFuture.postMessage('infoBarClicked');
    return;
  }
}, true);
""",
          forMainFrameOnly: false,
        ),
      if (_currentUrl.startsWith('https://live.bilibili.com'))
        const WebViewUserScript(
          source: """
(function() {
  function injectStyle() {
    if (document.getElementById('pili-live-style')) return;
    var s = document.createElement('style');
    s.id = 'pili-live-style';
    s.textContent = 'div.open-app-btn.bili-btn-warp {display:none !important;} #app__display-area > div.control-panel {display:none !important;}';
    (document.head || document.documentElement).appendChild(s);
  }
  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', injectStyle);
  } else {
    injectStyle();
  }
})();
""",
          forMainFrameOnly: false,
        ),
    ];
  }

  Widget _buildLinuxView(BuildContext context) {
    return _withControls(
      context,
      !_ready
          ? const SizedBox.shrink()
          : LinuxWebview(
              initialUrl: _currentUrl,
              userAgent: userAgent,
              userScripts: _getLinuxUserScripts(),
              onWebViewCreated: (ctr) {
                _linuxController = ctr;
              },
              onUrlChanged: (u) {
                final previousUrl = _currentUrl;
                _currentUrl = u;
                unawaited(_ensureLogin(Uri.tryParse(u)));
                if (_title.value.isEmpty || _title.value == previousUrl) {
                  _title.value = u;
                }
              },
              onTitleChanged: (t) {
                _title.value = t;
              },
              onProgress: (p) {
                _progress.value = p;
                if (p == 1) unawaited(_ensureLogin(Uri.tryParse(_currentUrl)));
              },
              onWebMessageReceived: (msg) {
                final msgStr = msg.toString();
                if (msgStr == 'finishButtonClicked') {
                  if (mounted) finishRoute(context);
                } else if (msgStr == 'infoBarClicked') {
                  final uri = Uri.tryParse(_currentUrl);
                  final targetOid =
                      uri?.queryParameters['oid'] ?? widget.oid?.toString();
                  if (targetOid != null) {
                    nav.links.video(int.parse(targetOid), null);
                  }
                }
              },
              onNavigationRequest: (request) async {
                final url = request.url;
                final uri = Uri.tryParse(url);
                if (request.isMainFrame) await _ensureLogin(uri);
                if (!request.isMainFrame ||
                    uri == null ||
                    const {
                      'http',
                      'https',
                      'about',
                      'data',
                      'blob',
                    }.contains(uri.scheme)) {
                  return NavigationDecision.navigate;
                }
                if (!widget.inApp) {
                  final handled = await nav.links.routeUri(
                    uri,
                    selfHandle: true,
                    off: widget.off,
                  );
                  if (handled) return NavigationDecision.prevent;
                }
                if (mounted) LinkOpener.open(url);
                return NavigationDecision.prevent;
              },
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (PlatformUtils.isLinux) {
      return _buildLinuxView(context);
    }
    final page = !_ready || _isPop
        ? const SizedBox.shrink()
        : InAppWebView(
            webViewEnvironment: webViewEnvironment,
            initialUserScripts: _appEnvironment
                ? UnmodifiableListView([
                    UserScript(
                      source: biliAppEnvironment,
                      injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
                      contentWorld: ContentWorld.PAGE,
                      forMainFrameOnly: true,
                    ),
                  ])
                : null,
            initialSettings: InAppWebViewSettings(
              clearCache: true,
              javaScriptEnabled: true,
              forceDark: ForceDark.AUTO,
              useHybridComposition: true,
              algorithmicDarkeningAllowed: true,
              useShouldOverrideUrlLoading: true,
              userAgent: userAgent,
              mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
            ),
            initialUrlRequest: URLRequest(
              url: WebUri.uri(Uri.tryParse(_currentUrl) ?? Uri()),
            ),
            onWebViewCreated: (InAppWebViewController controller) {
              _webViewController = controller
                ..addJavaScriptHandler(
                  handlerName: 'finishButtonClicked',
                  callback: (args) {
                    finishRoute(context);
                  },
                )
                ..addJavaScriptHandler(
                  handlerName: 'infoBarClicked',
                  callback: (args) async {
                    WebUri? uri = await controller.getUrl();
                    if (uri != null) {
                      String? oid = uri.queryParameters['oid'];
                      if (oid != null) {
                        nav.links.video(int.parse(oid), null);
                      }
                    }
                  },
                );
            },
            onProgressChanged: (controller, progress) {
              _progress.value = progress / 100;
            },
            onTitleChanged: (controller, title) {
              _title.value = title ?? '';
            },
            onCloseWindow: (controller) => finishRoute(context),
            onUpdateVisitedHistory: (_, uri, _) => _ensureLogin(uri?.uriValue),
            onLoadStop: (controller, uri) {
              unawaited(_ensureLogin(uri?.uriValue));
              final url = uri.toString();
              if (url.startsWith('https://www.bilibili.com/h5/note-app')) {
                controller
                  ..evaluateJavascript(
                    source: """
document.querySelector('.finish-btn').addEventListener('click', function() {
    window.flutter_inappwebview.callHandler('finishButtonClicked');
});
""",
                  )
                  ..evaluateJavascript(
                    source: """
document.querySelector('.info-bar').addEventListener('click', function() {
    window.flutter_inappwebview.callHandler('infoBarClicked');
});
""",
                  );
              } else if (url.startsWith('https://live.bilibili.com')) {
                controller.evaluateJavascript(
                  source: '''
document.styleSheets[0].insertRule('div.open-app-btn.bili-btn-warp {display:none;}', 0);
document.styleSheets[0].insertRule('#app__display-area > div.control-panel {display:none;}', 0);
                  ''',
                );
              }
              // _webViewController?.evaluateJavascript(
              //   source: '''
              //     document.querySelector('#internationalHeader').remove();
              //     document.querySelector('#message-navbar').remove();
              //   ''',
              // );
            },
            onDownloadStartRequest: PlatformUtils.isAndroid
                ? (controller, request) {
                    showAppDialog(
                      context: context,
                      builder: (context) {
                        String suggestedFilename = request.suggestedFilename
                            .toString();
                        final fileSize = request.contentLength.formatSize;
                        try {
                          suggestedFilename = Uri.decodeComponent(
                            suggestedFilename,
                          );
                        } catch (e) {
                          if (kDebugMode) debugPrint(e.toString());
                        }
                        final url = request.url.toString();
                        return AlertDialog(
                          title: Text(
                            tr('pages.webview.view.text_a61ea0db', [
                              suggestedFilename,
                            ]),
                            style: const TextStyle(fontSize: 18),
                          ),
                          content: SelectionText(url),
                          actions: [
                            TextButton(
                              onPressed: () => finishRoute(context),
                              child: Text(
                                tr('pages.webview.view.text_2cd0f3be'),
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.outline,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                if (finishRoute(context)) {
                                  LinkOpener.open(url);
                                }
                              },
                              child: Text(
                                tr('pages.webview.view.text_cabd8dc7', [
                                  fileSize,
                                ]),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                    _progress.value = 1;
                  }
                : null,
            shouldInterceptAjaxRequest: (controller, ajaxRequest) async {
              String url = ajaxRequest.url.toString();
              if (url.startsWith('//api.bilibili.com/x/note/add') &&
                  widget.title != null) {
                return ajaxRequest
                  ..data = ajaxRequest.data.toString().replaceFirst(
                    '&title=--&',
                    '&title=${widget.title}&',
                  );
              }
              return null;
            },
            shouldInterceptRequest: (controller, request) async {
              String url = request.url.toString();
              if (url.startsWith(
                'https://passport.bilibili.com/x/passport-login/web',
              )) {
                _progress.value = 1;
                return WebResourceResponse();
              }
              return null;
            },
            shouldOverrideUrlLoading: (controller, navigationAction) async {
              if (!widget.inApp) {
                final hasMatch = await nav.links.routeUri(
                  navigationAction.request.url?.uriValue ?? Uri(),
                  selfHandle: true,
                  off: widget.off,
                );
                // if (kDebugMode) debugPrint('webview: [$url], [$hasMatch]');
                if (hasMatch) {
                  _progress.value = 1;
                  return .CANCEL;
                }
              }
              final url = navigationAction.request.url.toString();
              if (_prefixRegex.hasMatch(url)) {
                if (context.mounted) {
                  final snackBar = SnackBar(
                    persist: false,
                    showCloseIcon: true,
                    content: Text(tr('pages.webview.view.text_87f41334')),
                    action: SnackBarAction(
                      label: tr('pages.webview.view.label_c771248e'),
                      onPressed: () => LinkOpener.open(url),
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(snackBar);
                }
                _progress.value = 1;
                return .CANCEL;
              }

              if (navigationAction.isForMainFrame) {
                await _ensureLogin(navigationAction.request.url?.uriValue);
              }
              return .ALLOW;
            },
          );
    return _withControls(context, page);
  }

  Widget _withControls(BuildContext context, Widget page) {
    if (widget.standalone && !_isPop) {
      return BrowserControls(
        fullscreen: _fullscreen,
        mobile: PlatformUtils.isMobile,
        nativeOverlay: PlatformUtils.isLinux,
        onBackHint: () => SmartDialog.showToast(
          tr('pages.webview.view.backAgain'),
          displayTime: const Duration(seconds: 2),
        ),
        title: SignalBuilder(
          builder: (_) => Text(
            _title.value.isEmpty ? _currentUrl : _title.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        actions: [
          if (PlatformUtils.isMobile) _orientationButton(context),
          _fullscreenButton,
          ...PlatformUtils.isLinux ? _linuxActions : _actions,
        ],
        progress: SignalBuilder(
          builder: (_) => _progress.value < 1
              ? LinearProgressIndicator(value: _progress.value)
              : const SizedBox.shrink(),
        ),
        child: page,
      );
    }
    return Scaffold(
      body: PlatformUtils.isLinux ? page : SafeArea(child: page),
    );
  }
}

/// Opens a GTK menu above the native WebView.
class _LinuxContextMenuButton extends StatefulWidget {
  const _LinuxContextMenuButton({required this.onSelected});

  final ValueChanged<WebviewMenuItem> onSelected;

  @override
  State<_LinuxContextMenuButton> createState() =>
      _LinuxContextMenuButtonState();
}

class _LinuxContextMenuButtonState extends State<_LinuxContextMenuButton> {
  static const _channel = MethodChannel(
    'io.github.wenxig.pilinarafuture/linux_context_menu',
  );
  static int _nextRequestId = 0;
  int? _requestId;

  Future<void> _show() async {
    if (_requestId != null) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    RenderObject? ancestor = box;
    while (ancestor != null && ancestor is! RenderView) {
      ancestor = ancestor.parent;
    }
    if (ancestor is! RenderView || ancestor.child == null) return;

    // Include the app's UI scaling, excluding the display's device pixel ratio.
    final rect = MatrixUtils.transformRect(
      box.getTransformTo(ancestor.child),
      Offset.zero & box.size,
    );
    final scale =
        ancestor.configuration.devicePixelRatio /
        ancestor.flutterView.devicePixelRatio;
    final entries = <WebviewMenuItem?>[
      ...WebviewMenuItem.values.take(WebviewMenuItem.values.length - 1),
      null,
      WebviewMenuItem.goBack,
    ];
    final requestId = ++_nextRequestId;
    _requestId = requestId;
    final int? index;
    try {
      index = await _channel.invokeMethod<int>('show', {
        'requestId': requestId,
        'items': entries.map((entry) => entry?.title).toList(),
        'x': rect.left * scale,
        'y': rect.top * scale,
        'width': rect.width * scale,
        'height': rect.height * scale,
      });
    } catch (error) {
      debugPrint('LinuxContextMenu.show failed: $error');
      return;
    } finally {
      _requestId = null;
    }
    if (!mounted) return;
    final value = index != null && index >= 0 && index < entries.length
        ? entries[index]
        : null;
    if (value != null) widget.onSelected(value);
  }

  @override
  void dispose() {
    if (_requestId case final requestId?) {
      unawaited(
        _channel
            .invokeMethod<void>('dismiss', {'requestId': requestId})
            .catchError((Object error) {
              debugPrint('LinuxContextMenu dismiss failed: $error');
            }),
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(Icons.more_vert),
    tooltip: MaterialLocalizations.of(context).showMenuTooltip,
    onPressed: _show,
  );
}
