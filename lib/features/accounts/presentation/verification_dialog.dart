import 'dart:convert' show jsonDecode;

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/browser_ready.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/accounts/presentation/native_geetest.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/webview.dart';
import 'package:pilinarafuture/plugin/linux_webview.dart';

class GeetestWebviewDialog extends StatefulWidget {
  const GeetestWebviewDialog(this.gt, this.challenge, {super.key});

  final String gt;
  final String challenge;

  @override
  State<GeetestWebviewDialog> createState() => _GeetestWebviewDialogState();

  static Future<Map<String, dynamic>?> geetest(
    BuildContext context,
    String gt,
    String challenge,
  ) {
    final verify = nativeGeetest;
    if (verify != null) return verify(gt, challenge);
    return showAppDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => GeetestWebviewDialog(gt, challenge),
    );
  }
}

class _GeetestWebviewDialogState extends State<GeetestWebviewDialog> {
  static const _geetestJsUri =
      'https://static.geetest.com/static/js/fullpage.0.0.0.js';
  static const _geetestConfigUri = 'https://api.geetest.com/gettype.php';

  static String _buildHtml(String gt, String challenge) {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final js =
        'var C,S,T,t;'
        'T=()=>{if(C&&S&&!t){t=Geetest(C).onSuccess(()=>R("success",t.getValidate())).onError(o=>R("error",o)).onClose(o=>R("close",o));t.onReady(()=>t.verify())}};'
        'geetest_$ts=(d)=>{'
        'if(!d||d.status!="success"){R("error",JSON.stringify(d));return};'
        'C=Object.assign({gt:"$gt",challenge:"$challenge",offline:false,new_captcha:true,product:"bind",width:"100%",https:true,protocol:"https://"},d.data);T()'
        '};'
        'G=()=>{S=1;T()};'
        'E=()=>{document.getElementById("E").textContent="验证码加载失败";R("error","geetest script load failed")}';

    return '<!DOCTYPE html><html><head><meta name="viewport" content="width=device-width"></head>'
        '<style>#E{position:fixed;inset:0;display:flex;align-items:center;justify-content:center;color:red}</style>'
        '<body><div id="E"></div>'
        '<script>'
        '${PlatformUtils.isLinux ? "R=(n,o)=>window.PiliNaraFuture.postMessage(n+':'+JSON.stringify(o))" : "R=(n,o)=>window.flutter_inappwebview?.callHandler(n,o)"};$js'
        '</script>'
        '<script src="$_geetestJsUri" onload="G()" onerror="E()"></script>'
        '<script src="$_geetestConfigUri?gt=$gt&callback=geetest_$ts" onerror="E()"></script>'
        '</body></html>';
  }

  @override
  Widget build(BuildContext context) {
    final html = _buildHtml(widget.gt, widget.challenge);

    if (PlatformUtils.isLinux) {
      return AlertDialog(
        title: Text(
          tr('pages.login.geetest.geetest_webview_dialog.text_bb015c60'),
        ),
        content: SizedBox(
          width: 300,
          height: 400,
          child: LinuxWebview(
            initialHtml: html,
            userAgent: BrowserUa.mob,
            incognito: true,
            onWebMessageReceived: (msg) {
              final msgStr = msg.toString();
              if (msgStr.startsWith("success:")) {
                final dataStr = msgStr.substring("success:".length);
                try {
                  final data = jsonDecode(dataStr);
                  if (data is Map<String, dynamic>) finishRoute(context, data);
                } on FormatException {
                  debugPrint('geetest decode error');
                }
              } else if (msgStr.startsWith("error:")) {
                debugPrint('geetest error');
              } else if (msgStr.startsWith('close:')) {
                dismissRoute(context);
              }
            },
          ),
        ),
      );
    }

    return Stack(
      children: [
        BrowserReady(
          builder: (context) => InAppWebView(
            webViewEnvironment: webViewEnvironment,
            initialSettings: InAppWebViewSettings(
              clearCache: true,
              javaScriptEnabled: true,
              forceDark: ForceDark.AUTO,
              useHybridComposition: true,
              algorithmicDarkeningAllowed: true,
              useShouldOverrideUrlLoading: true,
              userAgent: BrowserUa.mob,
              mixedContentMode: .MIXED_CONTENT_ALWAYS_ALLOW,

              incognito: true,
              allowFileAccess: false,
              allowsLinkPreview: false,
              allowContentAccess: false,
              useOnDownloadStart: false,
              geolocationEnabled: false,
              thirdPartyCookiesEnabled: false,
              enterpriseAuthenticationAppLinkPolicyEnabled: false,
              saveFormData: false,
              safeBrowsingEnabled: false,
              isFraudulentWebsiteWarningEnabled: false,
              domStorageEnabled: false,
              databaseEnabled: false,
              cacheEnabled: false,
              cacheMode: .LOAD_NO_CACHE,

              horizontalScrollBarEnabled: false,
              verticalScrollBarEnabled: false,
              overScrollMode: .NEVER,

              pageZoom: PlatformUtils.isIOS ? 3 : 1,
            ),
            initialData: InAppWebViewInitialData(data: html),
            onWebViewCreated: (ctr) {
              ctr
                ..addJavaScriptHandler(
                  handlerName: 'success',
                  callback: (args) {
                    if (args.isNotEmpty) {
                      if (args[0] case Map<String, dynamic> data) {
                        finishRoute(context, data);
                        return;
                      }
                    }
                    debugPrint('geetest invalid result');
                  },
                )
                ..addJavaScriptHandler(
                  handlerName: 'error',
                  callback: (args) {
                    debugPrint('geetest error');
                  },
                )
                ..addJavaScriptHandler(
                  handlerName: 'close',
                  callback: (args) => dismissRoute(context),
                );
            },
          ),
        ),
        Positioned(
          left: 8,
          top: 8,
          child: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => dismissRoute(context),
            tooltip: tr(
              'pages.login.geetest.geetest_webview_dialog.tooltip_3fd47edc',
            ),
          ),
        ),
      ],
    );
  }
}
