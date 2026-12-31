import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';

typedef CoinChoice = ({int count, bool like});

final class CoinOffer {
  const CoinOffer({
    required this.given,
    required this.available,
    required this.hasCopyright,
    this.allowLike = true,
  });
  final num given;
  final num? available;
  final bool hasCopyright;
  final bool allowLike;

  bool get atLimit => given >= (hasCopyright ? 2 : 1);
  bool accepts(int count) =>
      count >= 1 &&
      given + count <= (hasCopyright ? 2 : 1) &&
      (available == null || available! >= count);
}

/// Confirmation is scoped to one owner and content identity. The originating
/// balance owns the server receipt even if the user has left the page.
final class CoinAction {
  bool _busy = false;

  Future<void> run({
    required Object? Function() target,
    required CoinBalance Function() wallet,
    required CoinOffer Function() read,
    required Future<CoinChoice?> Function(CoinOffer offer) choose,
    required Future<LoadingState<void>> Function(CoinChoice choice) send,
    required void Function(CoinChoice choice, LoadingState<void> result)
    completed,
  }) async {
    if (_busy) return;
    final initial = target();
    if (initial == null) return;
    final balance = wallet();
    final offer = read();
    if (offer.atLimit) return;
    bool current() => identical(wallet(), balance) && target() == initial;
    _busy = true;
    try {
      final choice = await choose(offer);
      if (choice == null || !current()) return;
      final latest = read();
      if (!offer.accepts(choice.count) ||
          !latest.accepts(choice.count) ||
          (choice.like && (!offer.allowLike || !latest.allowLike))) {
        return;
      }
      final result = await send(choice);
      if (result.isSuccess) balance.spend(choice.count);
      if (current()) completed(choice, result);
    } finally {
      _busy = false;
    }
  }
}
