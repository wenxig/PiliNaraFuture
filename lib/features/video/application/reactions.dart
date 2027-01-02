import 'package:pilinarafuture/domain/action_scope.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/state/signals.dart';

enum ReactionAction { like, dislike, triple }

/// Only fields confirmed by the operation are present. A partial triple
/// response must not clear pre-existing likes or favorites.
final class ReactionReceipt {
  const ReactionReceipt({
    this.like,
    this.dislike,
    this.favorite,
    this.coin = false,
    this.message,
  });

  factory ReactionReceipt.triple({
    required bool liked,
    required bool saved,
    required bool paid,
    String? message,
  }) => ReactionReceipt(
    like: liked ? true : null,
    favorite: saved ? true : null,
    coin: paid,
    message: message,
  );

  final bool? like;
  final bool? dislike;
  final bool? favorite;
  final bool coin;
  final String? message;
}

typedef ReactionDelta = ({int likes, int coins, int favorites});
typedef ReactionSnapshot = ({bool liked, bool disliked, num coins, bool saved});
typedef ReadReactions = void Function(ReactionSnapshot value);

/// A media session has one set of controls shared by its embedded and
/// full-screen views. A background read can fill untouched fields, but a
/// newer user action always wins for the fields that it changed.
final class Reactions {
  Reactions({
    required Object? Function() owner,
    required this.wallet,
    required this.onChange,
  }) : _scope = ActionScope(owner);

  final ActionScope<ReactionAction> _scope;
  final CoinBalance Function() wallet;
  final void Function(ReactionDelta delta) onChange;
  final liked = signal(false);
  final disliked = signal(false);
  final given = signal<num>(0);
  final saved = signal(false);
  int _read = 0;
  int _vote = 0;
  int _money = 0;
  int _folder = 0;

  void reset({bool like = false, num coins = 0, bool favorite = false}) {
    _read++;
    _vote++;
    _money++;
    _folder++;
    liked.value = like;
    disliked.value = false;
    given.value = coins;
    saved.value = favorite;
  }

  ReadReactions read() {
    final generation = ++_read;
    final owner = _scope.identity();
    final vote = _vote;
    final money = _money;
    final folder = _folder;
    return (value) {
      if (generation != _read || owner == null || owner != _scope.identity()) {
        return;
      }
      if (vote == _vote) {
        liked.value = value.liked;
        disliked.value = !value.liked && value.disliked;
      }
      if (money == _money) given.value = value.coins;
      if (folder == _folder) saved.value = value.saved;
    };
  }

  /// Called after wallet confirmation by the separate coin picker.
  void paid(int coins, {required bool like}) => _apply(
    ReactionReceipt(like: like ? true : null),
    coins,
  );

  void favorite(bool added) => _apply(ReactionReceipt(favorite: added), 0);

  void _apply(ReactionReceipt receipt, int coins, {bool vote = true}) {
    var likes = 0;
    var favorites = 0;
    if (vote && (receipt.like != null || receipt.dislike != null)) {
      _vote++;
      final next = receipt.dislike == true
          ? false
          : receipt.like ?? liked.peek();
      likes = next == liked.peek()
          ? 0
          : next
          ? 1
          : -1;
      liked.value = next;
      disliked.value = next ? false : receipt.dislike ?? disliked.peek();
    }
    if (receipt.favorite case final value?) {
      _folder++;
      favorites = value == saved.peek()
          ? 0
          : value
          ? 1
          : -1;
      saved.value = value;
    }
    if (coins > 0) {
      _money++;
      given.value += coins;
    }
    if (coins > 0 || likes != 0 || favorites != 0) {
      onChange((likes: likes, coins: coins, favorites: favorites));
    }
  }

  int _lastVote = 0;
  int _confirmedVote = 0;
  Future<void> send(
    ReactionAction action, {
    required Future<LoadingState<ReactionReceipt>> Function() request,
    required void Function(LoadingState<ReactionReceipt>) completed,
    int tripleCoins = 2,
  }) => _scope.run(action, (current) async {
    final issued = ++_lastVote;
    final origin = wallet();
    final charge = action == ReactionAction.triple && given.peek() == 0
        ? tripleCoins
        : 0;
    final result = await request();
    final receipt = result.dataOrNull;
    final coins = receipt?.coin == true ? charge : 0;
    if (coins > 0) origin.spend(coins);
    if (!current() || !identical(origin, wallet())) return;
    if (receipt != null) {
      final vote = issued > _confirmedVote;
      if (vote && (receipt.like != null || receipt.dislike != null)) {
        _confirmedVote = issued;
      }
      _apply(receipt, coins, vote: vote);
    }
    if (issued == _lastVote || action == ReactionAction.triple) {
      completed(result);
    }
  });
}
