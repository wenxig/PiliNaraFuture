import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

/// One explicit selection, frozen by instance. A replacement login can have
/// the same UID. Check ownership before both network and local work.
final class LogoutSelection {
  LogoutSelection(
    Iterable<LoginAccount> accounts, {
    required this._owns,
    required this._logout,
    required this._remove,
  }) : _remaining = List.of(Set<LoginAccount>.identity()..addAll(accounts));

  final bool Function(LoginAccount) _owns;
  final Future<LoadingState<void>> Function(LoginAccount) _logout;
  final Future<void> Function(Iterable<LoginAccount>) _remove;
  final List<LoginAccount> _remaining;
  final _revoked = Set<LoginAccount>.identity();
  Future<void>? _pending;

  List<LoginAccount> get remaining =>
      List.unmodifiable(_remaining.where(_owns));

  Future<void> submit({required bool remote}) =>
      _pending ??= _submit(remote).whenComplete(() {
        _pending = null;
      });

  Future<void> _revoke(LoginAccount account) async {
    if (!_owns(account) || _revoked.contains(account)) return;
    try {
      if ((await _logout(account)).isSuccess) _revoked.add(account);
    } catch (_) {
      // A transport failure leaves this one account available for retry.
    }
  }

  Future<void> _submit(bool remote) async {
    final selected = remaining;
    if (remote) await Future.wait(selected.map(_revoke));
    final ready = selected
        .where((a) => _owns(a) && (!remote || _revoked.contains(a)))
        .toList();
    if (ready.isNotEmpty) {
      await _remove(ready);
      final removed = Set<LoginAccount>.identity()..addAll(ready);
      _remaining.removeWhere(removed.contains);
    }
    _remaining.removeWhere((account) => !_owns(account));
  }
}
