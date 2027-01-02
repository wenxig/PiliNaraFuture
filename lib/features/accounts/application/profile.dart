import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

late final AccountProfile mainProfile;

/// The selected session is the sole owner of the displayed and persisted
/// profile. Even two logins for the same member are distinct sessions.
final class AccountProfile {
  AccountProfile({
    required this._accounts,
    required this._balances,
    required this._read,
    required this._write,
    required this._fetch,
    required this._expire,
    required this._onFailure,
    this.onCacheFailure,
  }) {
    syncMainAccount();
  }

  final AccountSelection _accounts;
  final CoinBalances _balances;
  final UserInfoData? Function() _read;
  final Future<void> Function(UserInfoData profile) _write;
  final Future<LoadingState<UserInfoData>> Function(Account main) _fetch;
  final Future<void> Function(Account main) _expire;
  final void Function(Failure error) _onFailure;
  final void Function(Type error)? onCacheFailure;

  Future<void> _persist(UserInfoData info) async {
    try {
      await _write(info);
    } catch (error) {
      // A paid change that the server acknowledged must never ask for a retry
      // because the device cannot refresh its local copy.
      onCacheFailure?.call(error.runtimeType);
    }
  }

  final _reads = InFlight<Account, void>.identity();
  int _revision = 0;
  int _edited = 0;
  late Account _account;
  final _userInfo = signal(UserInfoData());
  final _isLogin = signal(false);
  ReadonlySignal<UserInfoData> get userInfo => _userInfo;
  ReadonlySignal<bool> get isLogin => _isLogin;
  late final ReadonlySignal<String> face = computed(
    () => _userInfo.value.face ?? '',
  );

  void syncMainAccount() {
    _revision++;
    _reads.clear();
    final main = _account = _accounts.main;
    final cache = _read();
    final current = main.isLogin && cache?.mid == main.mid
        ? cache!
        : UserInfoData(mid: main.isLogin ? main.mid : null);
    _userInfo.set(current, force: true);
    _balances.main.seed(current.money);
    // Switching between authenticated accounts also reloads dependent lists.
    _isLogin.set(main.isLogin, force: main.isLogin);
  }

  bool _isCurrent(Account main) =>
      identical(main, _account) && identical(main, _accounts.main);

  Future<void> refreshProfile() {
    final main = _account;
    if (!main.isLogin || !_isCurrent(main)) return Future.value();
    return _reads.run(main, () async {
      final revision = _revision;
      final edited = _edited;
      final balance = _balances.main;
      final coinRevision = balance.revision;
      final result = await _fetch(main);
      if (!_isCurrent(main) || revision != _revision) return;
      switch (result) {
        case Success(:final response) when response.isLogin == true:
          if (response.mid != main.mid) return;
          balance.update(response.money, revision: coinRevision);
          final local = edited != _edited ? _userInfo.peek() : null;
          final next = local == null && response.money == balance.amount
              ? response
              : response.withIdentity(
                  name: local?.uname,
                  avatar: local?.face,
                  money: balance.amount,
                );
          _userInfo.value = next;
          if (next != _read()) await _persist(next);
        case Success() || Failure(code: -101):
          await _expire(main);
        case Failure():
          _onFailure(result);
        case Loading():
          break;
      }
    });
  }

  /// Preserve newer name and avatar edits when a slower profile response
  /// fills in the remaining fields (level, verification, membership, etc.).
  Future<void> updateIdentity(
    Account main, {
    String? name,
    String? avatar,
    int spent = 0,
  }) async {
    if (!main.isLogin || !_isCurrent(main)) return;
    final info = _userInfo.peek();
    if (info.mid != main.mid) return;
    if ((name == null || name == info.uname) &&
        (avatar == null || avatar == info.face) &&
        spent == 0) {
      return;
    }
    _edited++;
    if (spent > 0) _balances.main.spend(spent);
    final updated = info.withIdentity(
      name: name,
      avatar: avatar,
      money: _balances.main.amount,
    );
    _userInfo.value = updated;
    await _persist(updated);
  }
}
