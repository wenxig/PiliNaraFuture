import 'package:pilinarafuture/features/accounts/application/selection.dart';

final coinBalances = CoinBalances(activeAccounts);

/// The same member ID can represent different sessions. A deleted login
/// should release its in-memory balance once its outstanding work finishes.
final class CoinBalances {
  CoinBalances(this.selection);

  final AccountSelection selection;
  final _entries = Expando<CoinBalance>();

  CoinBalance get main => _entries[selection.main] ??= CoinBalance();
}

final class CoinBalance {
  int _revision = 0;
  int get revision => _revision;
  num? _amount;
  num? get amount => _amount;

  /// Account restoration and lazy view creation can both offer a cached value.
  void seed(num? amount) {
    if (_revision == 0) _amount ??= amount;
  }

  /// A delayed read may predate a spend or a more recent profile update.
  void update(num? amount, {required int revision}) {
    if (revision != _revision || amount == null) return;
    _amount = amount;
    _revision++;
  }

  void spend(num coins) {
    if (_amount case final value?) _amount = value - coins;
    _revision++;
  }
}
