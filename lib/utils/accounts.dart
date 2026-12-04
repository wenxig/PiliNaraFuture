import 'package:pilinarafuture/http/init.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/login_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:hive_ce/hive.dart';

abstract final class Accounts {
  static late final Box<LoginAccount> account;
  static Box<LoginAccount>? _quarantine;
  static final List<Account> accountMode = List.filled(
    AccountType.values.length,
    AnonymousAccount(),
  );
  static bool get isMainVip => Pref.userInfoCache?.vipStatus == 1;
  static bool get isVideoVip => main == video ? isMainVip : true;
  static Account get main => accountMode[AccountType.main.index];
  static Account get video => accountMode[AccountType.video.index];
  static Account get heartbeat => accountMode[AccountType.heartbeat.index];
  static Account get history {
    final heartbeat = Accounts.heartbeat;
    if (heartbeat is AnonymousAccount) {
      return Accounts.main;
    }
    return heartbeat;
  }
  // static set main(Account account) => set(AccountType.main, account);

  static Future<void> init() async {
    account = await Hive.openBox(
      'account',
      compactionStrategy: (int entries, int deletedEntries) {
        return deletedEntries > 2;
      },
    );
  }

  static Future<void> refresh() {
    accountMode.fillRange(0, accountMode.length, AnonymousAccount());
    for (final a in account.values) {
      if (!a.isValid) continue;
      for (final t in a.type) {
        accountMode[t.index] = a;
      }
    }
    return Future.wait(
      (accountMode.toSet()..removeWhere((i) => i.activated)).map(
        Request.buvidActive,
      ),
    );
  }

  static Future<void> quarantineInvalid() async {
    final invalid = account
        .toMap()
        .entries
        .where((entry) => !entry.value.isValid)
        .toList();
    try {
      if (invalid.isEmpty && !await Hive.boxExists('accountQuarantine')) return;
      final quarantine = _quarantine ??= await Hive.openBox<LoginAccount>(
        'accountQuarantine',
      );
      for (final entry in invalid) {
        await quarantine.put(entry.key, entry.value);
        // Preserve a replacement imported while the box write was in flight.
        if (identical(account.get(entry.key), entry.value)) {
          await account.delete(entry.key);
        }
      }
    } catch (error) {
      await LoggerUtils.recordDiagnostic(
        '损坏的登录记录隔离失败',
        {'errorType': error.runtimeType.toString()},
        enabled: Pref.enableLog,
      );
    }
  }

  static Future<void> close() async {
    await Future.wait([account.close(), ?_quarantine?.close()]);
    _quarantine = null;
  }

  static Future<void> clear() async {
    await Future.wait([account.clear(), ?_quarantine?.clear()]);
    for (int i = 0; i < AccountType.values.length; i++) {
      accountMode[i] = AnonymousAccount();
    }
    await AnonymousAccount().delete();
    Request.buvidActive(AnonymousAccount());
  }

  static Future<void> deleteAll(Set<Account> accounts) async {
    final isLoginMain = Accounts.main.isLogin;
    for (int i = 0; i < AccountType.values.length; i++) {
      if (accounts.contains(accountMode[i])) {
        accountMode[i] = AnonymousAccount();
      }
    }
    await Future.wait(accounts.map((i) => i.delete()));
    if (isLoginMain && !Accounts.main.isLogin) {
      await LoginUtils.onLogoutMain();
    }
  }

  static Future<void> set(AccountType key, Account account) async {
    final oldAccount = accountMode[key.index]..type.remove(key);
    accountMode[key.index] = account..type.add(key);
    await Future.wait([?account.onChange(), ?oldAccount.onChange()]);
    if (!account.activated) await Request.buvidActive(account);
    switch (key) {
      case AccountType.main:
        await (account.isLogin
            ? LoginUtils.onLoginMain()
            : LoginUtils.onLogoutMain());
        break;
      case AccountType.heartbeat:
        MineController.anonymity.value = !account.isLogin;
        break;
      default:
        break;
    }
  }

  @pragma("vm:prefer-inline")
  static Account get(AccountType key) {
    return accountMode[key.index];
  }

  static Future<void> importJsonAccount(Map<String, dynamic> json) async {
    final res = json.map(
      (key, value) => MapEntry(key, LoginAccount.fromJson(value)),
    );
    if (res.values.any((account) => !account.isValid)) {
      throw const FormatException('登录备份包含无效的账号记录');
    }
    await Accounts.account.putAll(res);
    await Accounts.refresh();
    MineController.anonymity.value = !Accounts.heartbeat.isLogin;
    if (Accounts.main.isLogin) {
      await LoginUtils.onLoginMain();
    }
  }
}
