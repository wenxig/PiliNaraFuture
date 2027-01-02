import 'package:synchronized/synchronized.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

late final AccountActions accountActions;

final class StaleAccountSelection implements Exception {
  const StaleAccountSelection();
}

typedef AccountEffect = Future<void> Function(Account account);

/// Durable role changes are serialized. Publish only after storage succeeds,
/// then release the lock before running any network, UI or WebView work.
/// In particular, refreshing the profile can itself expire a login.
final class AccountActions {
  AccountActions({
    required this._records,
    required this._selection,
    required this._onMainChanged,
    required this._activate,
    required this._resetGuest,
  });

  final AccountRecords _records;
  final AccountSelection _selection;
  final AccountEffect _onMainChanged;
  final AccountEffect _activate;
  final Future<void> Function() _resetGuest;
  final _writes = Lock();

  Future<void> start() {
    _selection.restore(_records.values);
    return _activateSelected();
  }

  Future<void> _activateSelected() => Future.wait(
    _selection.byUsage.whereType<LoginAccount>().toSet().map(_activate),
  );

  Future<void> _change(
    Future<void> Function() write, {
    bool activate = false,
    bool resetGuest = false,
  }) => appPerformance.measure(Operation.accountChange, () async {
    final (previous, current) = await _writes.synchronized(() async {
      final old = _selection.main;
      await write();
      return (old, _selection.main);
    });
    await Future.wait([
      if (resetGuest) _resetGuest(),
      if (activate) _activateSelected(),
      if (!identical(previous, current) && identical(current, _selection.main))
        _onMainChanged(current),
    ]);
  });

  Future<void> acceptLogin(LoginAccount account) => _change(() async {
    if (!account.isValid) throw const FormatException('登录信息不完整');
    final previous = _records.lookup(account.storageKey);
    if (identical(previous, account)) return;
    // A temporary anonymous role stays hidden until the user restores it.
    // Replace its durable owner as well, so the role survives the next start.
    account.type
      ..clear()
      ..addAll(previous?.type ?? const {});
    await _records.saveLogin(account);
    _selection.apply({
      for (final type in AccountType.values)
        if (identical(_selection.get(type), previous)) type: account,
    }, hasLogin: true);
  }, resetGuest: true);

  Future<void> assign(
    Map<AccountType, Account> changes, {
    int? expectedRevision,
  }) {
    if (changes.isEmpty) return Future.value();
    final selected = Map<AccountType, Account>.unmodifiable(changes);
    return _change(() async {
      if (expectedRevision != null && expectedRevision != _selection.revision) {
        throw const StaleAccountSelection();
      }
      await _records.assign(selected);
      _selection.apply(selected, hasLogin: _records.isNotEmpty);
    }, activate: true);
  }

  Future<void> deleteAll(Iterable<Account> accounts) {
    final removed = Set<LoginAccount>.identity()
      ..addAll(accounts.whereType<LoginAccount>());
    return _change(() async {
      removed.removeWhere((a) => !_records.owns(a));
      if (removed.isEmpty) return;
      await _records.removeAll(removed);
      _selection.apply({
        for (final type in AccountType.values)
          if (removed.contains(_selection.get(type))) type: AnonymousAccount(),
      }, hasLogin: _records.isNotEmpty);
    });
  }

  Future<void> importJsonAccount(Map<String, dynamic> json) =>
      _change(() async {
        await _records.restore(json);
        _selection.restore(_records.values);
      }, activate: true);

  Future<void> clear() => _change(() async {
    await _records.clear();
    _selection.restore(const []);
  }, resetGuest: true);
}
