import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';

void main() {
  test('only an eligible confirmed amount and permitted like can be sent', () {
    for (final original in [false, true]) {
      for (final given in [0, 1, 2]) {
        for (final balance in <num?>[null, .5, 1, 2]) {
          final offer = CoinOffer(
            given: given,
            available: balance,
            hasCopyright: original,
          );
          for (final amount in [0, 1, 2, 3]) {
            expect(
              offer.accepts(amount),
              amount > 0 &&
                  (balance == null || balance >= amount) &&
                  amount + given <= (original ? 2 : 1),
            );
          }
        }
      }
    }
  });

  test('a cancelled, stale or duplicate confirmation never charges a different session', () async {
    final action = CoinAction();
    var wallet = CoinBalance()..seed(5);
    Object? target = 'one';
    var given = 0;
    var allowLike = true;
    final dialogs = <Completer<CoinChoice?>>[];
    final api = <Completer<LoadingState<void>>>[];
    final applied = <CoinChoice>[];
    Future<void> pay() => action.run(
      wallet: () => wallet,
      read: () => CoinOffer(
        given: given,
        available: wallet.amount,
        hasCopyright: true,
        allowLike: allowLike,
      ),
      target: () => target,
      choose: (offer) {
        dialogs.add(Completer<CoinChoice?>());
        return dialogs.last.future;
      },
      send: (choice) {
        api.add(Completer<LoadingState<void>>());
        return api.last.future;
      },
      completed: (choice, result) {
        if (result.isSuccess) applied.add(choice);
      },
    );
    const both = (count: 2, like: true);
    final first = pay();
    await pay();
    expect(dialogs, hasLength(1));
    dialogs.last.complete(null);
    await first;
    final stale = pay();
    target = 'next';
    dialogs.last.complete(both);
    await stale;
    final switched = pay();
    wallet = CoinBalance()..seed(7);
    dialogs.last.complete(both);
    await switched;
    final changed = pay();
    given = 1;
    dialogs.last.complete(both);
    await changed;
    given = 0;
    final hidden = pay();
    allowLike = false;
    dialogs.last.complete(both);
    await hidden;
    allowLike = true;
    expect(api, isEmpty);
    final owner = wallet;
    final accepted = pay();
    dialogs.last.complete(both);
    await Future<void>.value();
    await pay();
    expect(api, hasLength(1));
    wallet = CoinBalance()..seed(10);
    api.last.complete(const Success(null));
    await accepted;
    expect(owner.amount, 5);
    expect(wallet.amount, 10);
    expect(applied, isEmpty);
    final failure = pay();
    dialogs.last.complete(both);
    await Future<void>.value();
    api.last.complete(const Failure(null));
    await failure;
    expect(wallet.amount, 10);
    final retry = pay();
    dialogs.last.complete(both);
    await Future<void>.value();
    api.last.complete(const Success(null));
    await retry;
    expect(applied, [both]);
    expect(wallet.amount, 8);
  });
}
