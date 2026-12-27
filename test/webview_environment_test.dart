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
  const window = {navigator: {}, location: {hostname, protocol}};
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
      async function call(method) {
        let reply;
        b.biliCallbackReceived = (id, value) => {assert.equal(id, 17); reply = value;};
        const id = {callbackId: 17};
        b.postMessage(JSON.stringify({method, ...(b === w.biliInject ? {data:id} : id)}));
        await Promise.resolve();
        return reply;
      }
      assert.equal((await call('global.getAllSupport')).data.methods.join(), 'global.getContainerInfo');
      assert.equal((await call('global.getContainerInfo')).data.version, process.argv[3]);
      assert.notEqual((await call('auth.getUserInfo')).code, 0);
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
