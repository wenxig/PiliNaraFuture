import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/pages/webview/app_environment.dart';

void main() {
  test('native WebView UA follows the initial site and desktop override', () {
    for (final host in ['bilibili.com', 'live.bilibili.com', 'b23.tv']) {
      final uri = Uri.https(host);
      expect(browserUserAgent(uri, null), biliAppUserAgent);
      expect(browserUserAgent(uri, 'mob'), biliAppUserAgent);
      expect(browserUserAgent(uri, 'pc'), BrowserUa.pc);
    }
    for (final host in [
      'bilibili.com.example.org',
      'fakebilibili.com',
      'notb23.tv',
    ]) {
      expect(browserUserAgent(Uri.https(host), 'mob'), BrowserUa.mob);
    }
  });

  test(
    'Bili H5 profile stays document-local and answers V1/V2 queries',
    () async {
      final result = await Process.run('node', [
        '-e',
        r"""
const vm = require('node:vm');
const assert = require('node:assert/strict');
const script = new vm.Script(process.argv[1]);
function open(hostname, protocol = 'https:', frame = false) {
  const window = {navigator: {}, document: {cookie: ''}, location: {hostname, protocol}};
  window.window = window;
  window.top = frame ? {} : window;
  script.runInNewContext(window);
  return window;
}
(async () => {
  for (const w of [open('fakebilibili.com'), open('bilibili.com.example.org'),
      open('bilibili.com','http:'), open('bilibili.com','https:',true)]) {
    assert.equal(w.navigator.userAgent, undefined);
    assert.equal(w.biliInjectV2, undefined);
  }
  for (const host of ['bilibili.com','www.bilibili.com']) {
    const w = open(host);
    assert.equal(w.navigator.userAgent, process.argv[4]);
    assert.ok(w.navigator.userAgent.includes('BiliApp/' + process.argv[2]));
    assert.ok(w.navigator.userAgent.includes('mobi_app/android'));
    for (const b of [w.biliInject, w.biliInjectV2]) {
      const v2 = b === w.biliInjectV2;
      async function call(method, nestedJson = false) {
        let reply;
        b.biliCallbackReceived = (id, value) => {assert.equal(id, 17); reply = value;};
        const id = {callbackId: 17};
        b.postMessage(nestedJson
          ? {method, data: JSON.stringify(id)}
          : JSON.stringify({method, ...(v2 ? id : {data:id})}));
        await Promise.resolve();
        return reply;
      }
      const support = await call('global.getAllSupport');
      const container = await call('global.getContainerInfo');
      const info = v2 ? container.data : container;
      assert.equal(decodeURIComponent(info.deviceName), 'android');
      assert.equal(info.devicePlatform, 'android');
      assert.equal(info.modelName, 'android');
      assert.equal((await call('unknown.method')).code, 103);
      if (v2) {
        assert.equal((await call('auth.getUserInfo')).code, 103);
        assert.equal((await call('share.supportChannels')).code, 103);
        assert.equal(support.code, 0);
        assert.equal(support.data.methods.join(), 'global.getContainerInfo');
        assert.equal(container.code, 0);
        assert.equal(container.data.version, process.argv[3]);
        assert.equal(container.data.mobiApp, 'android');
      } else {
        // Digital-card H5 uses both array methods directly on the V1 callback.
        assert.ok(Array.isArray(support));
        assert.equal(support.indexOf('global.getContainerInfo'), 0);
        assert.ok(support.includes('global.getContainerInfo'));
        assert.ok((await call('global.getAllSupport', true)).includes('global.getContainerInfo'));
        assert.equal(container.version, process.argv[3]);
        assert.equal(container.mobi_app, 'android');
        assert.equal(container.build, Number(process.argv[2]));

        // Legacy AJAX and share SDKs access these values without isSupport().
        const channels = await call('share.supportChannels');
        assert.ok(Array.isArray(channels));
        assert.equal(channels.includes('COPY'), false);
        const user = () => call('auth.getUserInfo');
        assert.equal((await user()).state.toString(), '0');
        w.document.cookie = 'otherDedeUserID=3; DedeUserID=42; bili_jct=private';
        const loggedIn = await user();
        assert.equal(loggedIn.state.toString(), '1');
        assert.equal(loggedIn.mid, 42);
        assert.equal(JSON.stringify(loggedIn).includes('private'), false);
        w.document.cookie = 'otherDedeUserID=3; DedeUserID=42bad';
        assert.equal((await user()).state, 0);
        Object.defineProperty(w.document, 'cookie', {get() { throw Error('disabled'); }});
        assert.equal((await user()).state, 0);
      }
    }
  }
})();
""",
        biliAppEnvironment,
        Constants.androidBuild.toString(),
        Constants.androidVersion,
        browserUserAgent(Uri.https('www.bilibili.com'), null),
      ]);
      expect(result.exitCode, 0, reason: result.stderr.toString());
    },
  );
}
