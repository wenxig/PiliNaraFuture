import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/http/init.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/login_utils.dart';

abstract final class Accounts {
  static Future<void> refresh() {
    activeAccounts.restore(accountRecords.values);
    return Future.wait(
      (activeAccounts.byUsage.toSet()..removeWhere((i) => i.activated)).map(
        Request.buvidActive,
      ),
    );
  }

  static Future<void> clear() async {
    await accountRecords.clear();
    activeAccounts.restore(const []);
    await AnonymousAccount().reset();
    Request.buvidActive(AnonymousAccount());
  }

  static Future<void> deleteAll(Set<Account> accounts) async {
    final previous = activeAccounts.main;
    final removed = Set<Account>.identity()..addAll(accounts);
    final remaining = accountRecords.values.any((a) => !removed.contains(a));
    activeAccounts.apply({
      for (final type in AccountType.values)
        if (removed.contains(activeAccounts.get(type)))
          type: AnonymousAccount(),
    }, hasLogin: remaining);
    await Future.wait(
      accounts.whereType<LoginAccount>().map(accountRecords.remove),
    );
    if (previous.isLogin && !activeAccounts.main.isLogin) {
      await LoginUtils.onLogoutMain();
    }
  }

  static Future<void> assign(Map<AccountType, Account> changes) async {
    if (changes.isEmpty) return;
    await accountRecords.assign(changes);
    activeAccounts.apply(changes, hasLogin: accountRecords.isNotEmpty);
    await Future.wait(
      changes.values
          .toSet()
          .where((a) => !a.activated)
          .map(Request.buvidActive),
    );
    final main = changes[AccountType.main];
    if (main != null && identical(main, activeAccounts.main)) {
      await (main.isLogin
          ? LoginUtils.onLoginMain()
          : LoginUtils.onLogoutMain());
    }
  }

  static Future<void> importJsonAccount(Map<String, dynamic> json) async {
    await accountRecords.restore(json);
    await Accounts.refresh();
    if (activeAccounts.main.isLogin) {
      await LoginUtils.onLoginMain();
    }
  }
}
