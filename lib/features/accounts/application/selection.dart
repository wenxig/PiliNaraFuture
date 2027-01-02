import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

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
  final _searchRevision = ValueNotifier(0);
  ValueListenable<int> get searchRevision => _searchRevision;
  Account? get _searchAccount => _anonymous.value ? null : get(.recommend);
  bool canRecordSearch({required bool enabled}) => enabled && !_anonymous.value;
  final _versions = {
    for (final type in AccountType.values) type: ValueNotifier(0),
  };
  ValueListenable<int> roleRevision(AccountType type) => _versions[type]!;

  /// Observe a group of roles once per atomic selection, including a new
  /// login for the same UID. Changes to other roles do not interrupt a session.
  VoidCallback listenRoles(
    Set<AccountType> roles,
    void Function(Set<AccountType>) changed,
  ) {
    final prior = {for (final role in roles) role: get(role)};
    void update() {
      final delta = <AccountType>{};
      for (final role in prior.keys) {
        final current = get(role);
        if (identical(current, prior[role])) continue;
        prior[role] = current;
        delta.add(role);
      }
      if (delta.isNotEmpty) changed(delta);
    }

    for (final role in prior.keys) {
      roleRevision(role).addListener(update);
    }
    return () {
      for (final role in prior.keys) {
        roleRevision(role).removeListener(update);
      }
    };
  }

  /// New sign-ins (including the same UID) invalidate old editors. Switching
  /// only the playback or history account must leave drafts usable.
  ValueListenable<int> get mainRevision => roleRevision(.main);
  int _revision = 0;
  int get revision => _revision;
  List<Account> get byUsage => List.unmodifiable(_roles);

  Account get(AccountType role) => _roles[role.index];
  Account get main => get(.main);
  MainSession captureMain() => MainSession._(this);

  Account get video => get(.video);
  Account get heartbeat => get(.heartbeat);
  Account get history => heartbeat is AnonymousAccount ? main : heartbeat;

  bool get isMainVip {
    if (!main.isLogin) return false;
    final cache = localBoxes.cachedProfile;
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
    final previousSearch = _searchAccount;
    final changed = <AccountType>[];
    for (final entry in changes.entries) {
      if (identical(get(entry.key), entry.value)) continue;
      _roles[entry.key.index] = entry.value;
      changed.add(entry.key);
    }
    _revision++;
    _anonymous.value = hasLogin && !heartbeat.isLogin;
    if (!identical(previousSearch, _searchAccount)) _searchRevision.value++;
    for (final type in changed) {
      _versions[type]!.value++;
    }
  }
}

/// Bind an editor or private read to one continuous sign-in. Identity guards
/// synchronous role updates. The revision also rejects A → B → A.
final class MainSession {
  MainSession._(this._accounts)
    : account = _accounts.main,
      _revision = _accounts.mainRevision.value;

  final AccountSelection _accounts;
  final Account account;
  final int _revision;

  bool get current =>
      _revision == _accounts.mainRevision.value &&
      identical(account, _accounts.main);
}
