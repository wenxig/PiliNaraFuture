import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/http/browser_relay.dart';

void main() {
  test('中转地址仅允许 HTTPS 或本机 HTTP，禁止内嵌身份及查询参数', () {
    for (final url in [
      'https://proxy.example/relay',
      'http://[::1]:4000',
      'http://localhost:8765',
      'http://127.0.0.1:8080',
    ]) {
      expect(BrowserRelay.valid(url), isTrue, reason: url);
    }
    for (final url in [
      'http://example.org',
      'http://localhost.evil',
      'socks5://localhost:8080',
      'https://user@proxy.test',
      'https://a.test?token=x',
      'https://a.test/#x',
      '',
    ]) {
      expect(BrowserRelay.valid(url), isFalse, reason: url);
    }
  });

  test('仅 API、含资源和关闭转发，保留签名网址及目标域名限制', () {
    const address = 'https://proxy.example/relay';
    const api = 'https://api.bilibili.com/x?q=a%2Bb&n=2';
    const cdn = 'https://v.bilivideo.com/file?sign=abc%2F123';
    const relay = BrowserRelay(address: address);
    expect(Uri.parse(relay.route(api)).queryParameters['url'], api);
    expect(relay.route(cdn), cdn);
    expect(relay.route(api, resource: true), api);
    const all = BrowserRelay(address: address, resources: true);
    expect(
      Uri.parse(all.route(cdn, resource: true)).queryParameters['url'],
      cdn,
    );
    expect(const BrowserRelay().route(api), api);
    for (final url in [
      'https://bilibili.com.bad.org/x',
      'https://evilbilibili.com',
      'https://api.bilibili.com:8888',
      'http://api.bilibili.com',
      'https://user@api.bilibili.com',
      'blob:https://example.org/x',
      'data:text/plain,hello',
    ]) {
      expect(all.route(url), url);
    }
  });
}
