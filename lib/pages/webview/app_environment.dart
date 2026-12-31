import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/pages/webview/session.dart';

const biliAppUserAgent =
    'Mozilla/5.0 (Linux; Android 15; android; wv) AppleWebKit/537.36 '
    '(KHTML, like Gecko) Version/4.0 Chrome/131.0.0.0 Mobile Safari/537.36 '
    'os/android model/android build/${Constants.androidBuild} osVer/15 sdkInt/35 network/2 '
    'BiliApp/${Constants.androidBuild} mobi_app/android channel/master innerVer/${Constants.androidBuild}';

// Both engines set the UA per WebView, before the first navigation.
String browserUserAgent(Uri? initial, String? mode) {
  if (mode == 'pc') return BrowserUa.pc;
  if (initial?.scheme == 'https' &&
      (isBiliPage(initial) || initial?.host == 'b23.tv')) {
    return biliAppUserAgent;
  }
  return mode == 'mob' ? BrowserUa.mob : BrowserUa.platform;
}

const biliAppEnvironment =
    '''
(() => {
  if (window !== window.top || location.protocol !== 'https:' ||
      !(location.hostname === 'bilibili.com' || location.hostname.endsWith('.bilibili.com'))) return;

  const build = ${Constants.androidBuild};
  const version = '${Constants.androidVersion}';
  const ua = '$biliAppUserAgent';
  for (const [name, value] of Object.entries({
    userAgent: ua, appVersion: ua.slice(8), platform: 'Linux armv8l'
  })) {
    try { Object.defineProperty(navigator, name, {configurable: true, get: () => value}); }
    catch (_) {}
  }

  // B站 H5 SDK owns BiliJsBridge and installs biliCallbackReceived itself.
  // V1 callbacks consume raw arrays/objects. V2 wraps results in {code, data}.
  // Some V1 clients skip capability checks and consume the callback directly.
  // Never expose native credentials or advertise these partial fallbacks.
  function legacyUserInfo() {
    let mid = 0;
    try {
      const match = (document.cookie + ';').match(/(?:^|; *)DedeUserID=([0-9]+);/);
      if (match && Number.isSafeInteger(Number(match[1]))) mid = Number(match[1]);
    } catch (_) {} // Cookie access can be disabled by the WebView.
    return {state: mid > 0 ? 1 : 0, mid, userName: '', face: ''};
  }

  function bridge(v2) {
    return {
      postMessage(raw) {
        let request;
        try { request = typeof raw === 'string' ? JSON.parse(raw) : raw; }
        catch (_) { return; }
        let data = request?.data;
        if (!v2 && typeof data === 'string') {
          try { data = JSON.parse(data); } catch (_) { return; }
        }
        const id = v2 ? request?.callbackId : data?.callbackId ?? request?.callbackId;
        if (id == null) return;
        let reply;
        switch (request.method) {
          case 'global.getAllSupport': {
            const methods = ['global.getContainerInfo'];
            reply = v2 ? {code: 0, data: {methods}} : methods;
            break;
          }
          case 'global.getContainerInfo': {
            const info = {
              platform: 'android', device: 'phone', mobiApp: 'android', version, build,
              deviceName: 'android', modelName: 'android', devicePlatform: 'android'
            };
            reply = v2 ? {code: 0, data: info} : {...info, mobi_app: info.mobiApp};
            break;
          }
          default:
            if (!v2 && request.method === 'auth.getUserInfo') {
              reply = legacyUserInfo();
            } else if (!v2 && request.method === 'share.supportChannels') {
              reply = [];
            } else {
              reply = {code: 103, msg: 'not support', data: null};
            }
        }
        Promise.resolve().then(() => this.biliCallbackReceived?.(id, reply));
      }
    };
  }
  window.biliInject ??= bridge(false);
  window.biliInjectV2 ??= bridge(true);
})();
''';
