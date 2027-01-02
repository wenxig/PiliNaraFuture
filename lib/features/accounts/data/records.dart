import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

final accountRecords = AccountRecords();

/// The compatibility boundary for existing Hive records. Only explicit login
/// and restore can create a record. All background writes require the exact
/// instance still owned by this store, even when the new account has the same ID.
final class AccountRecords {
  late final Box<LoginAccount> _box;
  Box<LoginAccount>? _quarantine;
  final _deleting = Set<LoginAccount>.identity();

  Future<void> open() async {
    _box = await Hive.openBox<LoginAccount>(
      'account',
      compactionStrategy: (entries, deletedEntries) => deletedEntries > 2,
    );
  }

  bool get isEmpty => _box.isEmpty;
  bool get isNotEmpty => _box.isNotEmpty;

  Stream<bool> watchPresence() => Stream<bool>.multi((events) {
    final changes = _box.watch().listen(
      (_) => events.add(isNotEmpty),
      onDone: events.close,
      onError: events.addError,
    );
    events
      ..onCancel = changes.cancel
      ..add(isNotEmpty);
  }).distinct();
  Iterable<LoginAccount> get values => _box.values;
  LoginAccount? lookup(String key) => _box.get(key);
  Map<String, LoginAccount> snapshot() =>
      _box.toMap().cast<String, LoginAccount>();

  Future<void> saveLogin(LoginAccount account) =>
      _box.put(account.storageKey, account);

  bool owns(LoginAccount account) =>
      !_deleting.contains(account) &&
      identical(_box.get(account.storageKey), account);

  Future<void> persist(Account account) async {
    if (account is LoginAccount && owns(account)) await saveLogin(account);
  }

  Future<void> remove(LoginAccount account) => removeAll([account]);

  Future<void> removeAll(Iterable<LoginAccount> accounts) async {
    final owned = accounts.where(owns).toList(growable: false);
    if (owned.isEmpty) return;
    _deleting.addAll(owned);
    try {
      await _box.deleteAll(owned.map((a) => a.storageKey));
      await Future.wait(owned.map((a) => a.cookieJar.deleteAll()));
    } finally {
      _deleting.removeAll(owned);
    }
  }

  /// Reconcile against stored roles as a temporary anonymous session does
  /// not change them. One Hive batch persists all roles and affected records.
  Future<void> assign(Map<AccountType, Account> changes) async {
    if (changes.isEmpty) return;
    for (final account in changes.values) {
      if (account is LoginAccount && !owns(account)) {
        throw StateError('账号已失效');
      }
    }
    await _writeRoles(changes, const {});
  }

  Future<void> _writeRoles(
    Map<AccountType, Account> changes,
    Map<String, LoginAccount> imported,
  ) async {
    final original = Map<LoginAccount, Set<AccountType>>.identity();
    for (final account
        in values
            .where((a) => !imported.containsKey(a.storageKey))
            .followedBy(imported.values)) {
      for (final entry in changes.entries) {
        final selected = identical(entry.value, account);
        if (account.type.contains(entry.key) == selected) continue;
        original.putIfAbsent(account, () => Set.of(account.type));
        if (selected) {
          account.type.add(entry.key);
        } else {
          account.type.remove(entry.key);
        }
      }
    }
    if (original.isEmpty && imported.isEmpty) return;
    try {
      await _box.putAll({
        ...imported,
        for (final a in original.keys) a.storageKey: a,
      });
    } catch (_) {
      for (final entry in original.entries) {
        entry.key.type
          ..clear()
          ..addAll(entry.value);
      }
      rethrow;
    }
  }

  Future<void> restore(Map<String, dynamic> backup) async {
    final records = <String, LoginAccount>{};
    for (final value in backup.values) {
      if (value is! Map<Object?, Object?>) {
        throw const FormatException('登录备份包含无效的账号记录');
      }
      final account = LoginAccount.fromJson(value);
      if (!account.isValid || records.containsKey(account.storageKey)) {
        throw const FormatException('登录备份包含无效或重复的账号记录');
      }
      records[account.storageKey] = account;
    }
    // Preserve unmentioned roles of other accounts. When restoring older
    // backups with duplicate roles the last owner wins, just as on startup.
    await _writeRoles({
      for (final record in records.values)
        for (final role in record.type) role: record,
    }, records);
  }

  Future<void> quarantineInvalid() async {
    final invalid = _box
        .toMap()
        .entries
        .where((e) => !e.value.isValid)
        .toList();
    if (invalid.isEmpty && !await Hive.boxExists('accountQuarantine')) return;
    final target = _quarantine ??= await Hive.openBox<LoginAccount>(
      'accountQuarantine',
    );
    for (final entry in invalid) {
      await target.put(entry.key, entry.value);
      if (identical(_box.get(entry.key), entry.value)) {
        await _box.delete(entry.key);
      }
    }
  }

  Future<void> compact() => _box.compact();
  Future<void> clear() async {
    await Future.wait([_box.clear(), ?_quarantine?.clear()]);
  }

  Future<void> close() async {
    await Future.wait([_box.close(), ?_quarantine?.close()]);
    _quarantine = null;
  }
}
