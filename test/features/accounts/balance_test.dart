import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void main() {
  test('late profile reads and cache restores cannot undo a payment', () {
    final balance = CoinBalance()..seed(12.5);
    final revision = balance.revision;
    balance
      ..spend(2)
      ..seed(12.5)
      ..update(12.5, revision: revision);
    expect(balance.amount, 10.5);
    balance.update(11, revision: balance.revision);
    expect(balance.amount, 11);
  });

  test('unknown balance remains unknown until a current read', () {
    final balance = CoinBalance();
    final pending = balance.revision;
    balance
      ..spend(1)
      ..seed(90)
      ..update(90, revision: pending);
    expect(balance.amount, isNull);
    balance.update(0, revision: balance.revision);
    expect(balance.amount, 0);
  });

  test('account switches and new logins with the same ID are isolated', () {
    LoginAccount login(String id) => LoginAccount(
      BiliCookieJar.fromJson({'DedeUserID': id}),
      null,
      null,
      null,
      'test',
    );
    final selection = AccountSelection();
    final balances = CoinBalances(selection);
    final first = login('1');
    selection.apply({.main: first}, hasLogin: true);
    final pending = balances.main..seed(10);
    selection.apply({.main: login('2')}, hasLogin: true);
    expect(balances.main.amount, isNull);
    balances.main.seed(50);
    pending.spend(2);
    expect(balances.main.amount, 50);
    selection.apply({.main: first}, hasLogin: true);
    expect(balances.main.amount, 8);
    selection.apply({.main: login('1')}, hasLogin: true);
    expect(balances.main.amount, isNull);
    selection.apply({.main: AnonymousAccount()}, hasLogin: false);
    expect(balances.main.amount, isNull);
  });
}
