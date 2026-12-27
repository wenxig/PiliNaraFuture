import 'package:pilinarafuture/common/constants.dart';

// WebView settings apply to the entire tab, including external redirects.
// Keep this profile local to each Bilibili document instead.
const biliAppEnvironment =
    '''
(() => {
  if (window !== window.top || location.protocol !== 'https:' ||
      !(location.hostname === 'bilibili.com' || location.hostname.endsWith('.bilibili.com'))) return;

  const build = ${Constants.androidBuild};
  const version = '${Constants.androidVersion}';
  const ua = 'Mozilla/5.0 (Linux; Android 15; android; wv) AppleWebKit/537.36 ' +
    '(KHTML, like Gecko) Version/4.0 Chrome/131.0.0.0 Mobile Safari/537.36 ' +
    'os/android model/android build/' + build + ' osVer/15 sdkInt/35 network/2 ' +
    'BiliApp/' + build + ' mobi_app/android channel/master innerVer/' + build;
  for (const [name, value] of Object.entries({
    userAgent: ua, appVersion: ua.slice(8), platform: 'Linux armv8l'
  })) {
    try { Object.defineProperty(navigator, name, {configurable: true, get: () => value}); }
    catch (_) {}
  }

  // B站 H5 SDK owns BiliJsBridge and installs biliCallbackReceived itself.
  // V1 puts callbackId inside data, V2 puts it at the top level.
  function bridge() {
    return {
      postMessage(raw) {
        let request;
        try { request = typeof raw === 'string' ? JSON.parse(raw) : raw; }
        catch (_) { return; }
        const id = request?.callbackId ?? request?.data?.callbackId;
        if (id == null) return;
        let reply;
        switch (request.method) {
          case 'global.getAllSupport':
            reply = {code: 0, data: {methods: ['global.getContainerInfo']}};
            break;
          case 'global.getContainerInfo':
            reply = {code: 0, data: {
              platform: 'android', device: 'phone', mobiApp: 'android', version, build
            }};
            break;
          default:
            reply = {code: 404, msg: 'Unsupported method', data: {}};
        }
        Promise.resolve().then(() => this.biliCallbackReceived?.(id, reply));
      }
    };
  }
  window.biliInject ??= bridge();
  window.biliInjectV2 ??= bridge();
})();
''';
