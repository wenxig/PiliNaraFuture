import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/pages/webview/session.dart';

void main() {
  test('only Bilibili HTTP pages can trigger cookie sync', () {
    for (final url in ['https://bilibili.com', 'http://a.live.bilibili.com/']) {
      expect(isBiliPage(Uri.parse(url)), isTrue);
    }
    for (final url in [
      'https://fakebilibili.com',
      'https://bilibili.com.example.org',
      'https://bilibili.com@other.org',
      'file://bilibili.com/',
      'about:blank',
    ]) {
      expect(isBiliPage(Uri.parse(url)), isFalse);
    }
    expect(isBiliPage(null), isFalse);
  });

  test('restore missing or mismatched login cookies only', () {
    const account = {
      'SESSDATA': 'session',
      'DedeUserID': '42',
      'bili_jct': 'csrf',
    };
    expect(needsLoginCookies({}, account), isFalse);
    expect(needsLoginCookies(account, {...account, 'theme': 'dark'}), isFalse);
    for (final key in account.keys) {
      expect(needsLoginCookies(account, {...account}..remove(key)), isTrue);
      expect(needsLoginCookies(account, {...account, key: 'old'}), isTrue);
    }
  });
}
