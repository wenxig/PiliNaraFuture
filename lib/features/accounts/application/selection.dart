import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

final activeAccounts = AccountSelection();

/// Runtime ownership is by instance, even when two logins have the same ID.
/// Changes are published together so observers cannot see a half-switched set.
final class AccountSelection {
  final _roles = List<Account>.filled(
    AccountType.values.length,
    AnonymousAccount(),
  );
  final _anonymous = ValueNotifier(false);
  ValueListenable<bool> get anonymity => _anonymous;
  bool canRecordSearch({required bool enabled}) => enabled && !_anonymous.value;
  final _mainRevision = ValueNotifier(0);

  /// New sign-ins (including the same UID) invalidate old editors. Switching
  /// only the playback or history account must leave drafts usable.
  ValueListenable<int> get mainRevision => _mainRevision;
  int _revision = 0;
  int get revision => _revision;
  List<Account> get byUsage => List.unmodifiable(_roles);

  Account get(AccountType role) => _roles[role.index];
  Account get main => get(.main);
  Account get video => get(.video);
  Account get heartbeat => get(.heartbeat);
  Account get history => heartbeat is AnonymousAccount ? main : heartbeat;

  bool get isMainVip {
    if (!main.isLogin) return false;
    final cache = Pref.userInfoCache;
    return cache?.mid == main.mid && cache?.vipStatus == 1;
  }

  bool get isVideoVip => main == video ? isMainVip : true;

  void restore(Iterable<LoginAccount> records) {
    final next = <AccountType, Account>{
      for (final type in AccountType.values) type: AnonymousAccount(),
    };
    var hasLogin = false;
    for (final account in records) {
      if (!account.isValid) continue;
      hasLogin = true;
      for (final type in account.type) {
        next[type] = account;
      }
    }
    apply(next, hasLogin: hasLogin);
  }

  void apply(Map<AccountType, Account> changes, {required bool hasLogin}) {
    final previous = main;
    for (final entry in changes.entries) {
      _roles[entry.key.index] = entry.value;
    }
    _revision++;
    if (!identical(previous, main)) _mainRevision.value++;
    _anonymous.value = hasLogin && !heartbeat.isLogin;
  }
}
