import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/balance.dart';
import 'package:pilinarafuture/features/video/application/reactions.dart';

void main() {
  Object? target;
  late CoinBalance balance;
  late Reactions reactions;
  final done = <LoadingState<ReactionReceipt>>[];
  final changes = <ReactionDelta>[];
  final tasks = <Completer<LoadingState<ReactionReceipt>>>[];
  setUp(() {
    target = Object();
    balance = CoinBalance()..seed(12);
    done.clear();
    changes.clear();
    tasks.clear();
    reactions = Reactions(
      owner: () => target,
      wallet: () => balance,
      onChange: changes.add,
    );
  });

  Future<void> start(ReactionAction action, {int coins = 2}) => reactions.send(
    action,
    tripleCoins: coins,
    request: () {
      final work = Completer<LoadingState<ReactionReceipt>>();
      tasks.add(work);
      return work.future;
    },
    completed: done.add,
  );
  test('partial acknowledgments change only their confirmed fields and duplicates join', () async {
    reactions.reset(like: true);
    final first = start(.triple);
    expect(start(.triple), same(first));
    tasks.single.complete(
      Success(ReactionReceipt.triple(liked: false, saved: false, paid: true)),
    );
    await first;
    expect(balance.amount, 10);
    expect(reactions.saved.value, isFalse);
    expect(reactions.given.value, 2);
    expect(reactions.liked.value, isTrue);
    expect(changes.single, (likes: 0, coins: 2, favorites: 0));
    final next = start(.triple);
    tasks.last.complete(
      Success(ReactionReceipt.triple(liked: true, saved: true, paid: true)),
    );
    await next;
    expect(balance.amount, 10);
    expect(changes.last, (likes: 0, coins: 0, favorites: 1));
  });
  test('a paid receipt belongs to the original wallet, even after switching account and episode', () async {
    final original = balance;
    final pending = start(.triple, coins: 1);
    balance = CoinBalance()..seed(21);
    target = Object();
    reactions.reset();
    tasks.single.complete(
      Success(ReactionReceipt.triple(liked: true, saved: true, paid: true)),
    );
    await pending;
    expect(original.amount, 11);
    expect(balance.amount, 21);
    expect(changes, isEmpty);
    expect(done, isEmpty);
    expect(reactions.saved.value, isFalse);
    expect(reactions.given.value, 0);
  });
  test(
    'a rejected later vote does not erase an earlier confirmed one',
    () async {
      final a = start(.like);
      final b = start(.dislike);
      tasks.last.complete(const Failure('offline'));
      await b;
      tasks.first.complete(const Success(ReactionReceipt(like: true)));
      await a;
      expect(reactions.liked.value, isTrue);
      expect(reactions.disliked.value, isFalse);
      expect(changes.single, (likes: 1, coins: 0, favorites: 0));
      expect(done.single, isA<Failure>());
    },
  );
  test('newer votes win even if an earlier request finishes later', () async {
    reactions.reset(like: true);
    final a = start(.like);
    final b = start(.dislike);
    tasks.last.complete(const Success(ReactionReceipt(dislike: true)));
    await b;
    tasks.first.complete(const Success(ReactionReceipt(like: true)));
    await a;
    expect(reactions.liked.value, isFalse);
    expect(reactions.disliked.value, isTrue);
    expect(changes.single, (likes: -1, coins: 0, favorites: 0));
    expect(done, hasLength(1));
  });
  test(
    'status queries preserve user changes while populating independent fields',
    () {
      final previous = reactions.read();
      final fill = reactions.read();
      reactions.paid(1, like: true);
      previous((liked: false, disliked: true, coins: 2, saved: false));
      fill((liked: false, disliked: true, coins: 0, saved: true));
      expect(reactions.liked.value, isTrue);
      expect(reactions.disliked.value, isFalse);
      expect(reactions.given.value, 1);
      expect(reactions.saved.value, isTrue);
      final second = reactions.read();
      reactions.favorite(false);
      second((liked: true, disliked: false, coins: 1, saved: true));
      expect(reactions.saved.value, isFalse);
      expect(changes, [
        (likes: 1, coins: 1, favorites: 0),
        (likes: 0, coins: 0, favorites: -1),
      ]);
      final late = reactions.read();
      target = Object();
      late((liked: false, disliked: true, coins: 0, saved: true));
      expect(reactions.saved.value, isFalse);
    },
  );
  test('server failure does not alter counts and a disposed owner ignores pending requests', () async {
    final failure = start(.triple);
    tasks.last.complete(const Failure('offline'));
    await failure;
    expect(done.single, isA<Failure>());
    final late = start(.like);
    target = null;
    tasks.last.complete(const Success(ReactionReceipt(like: true)));
    await late;
    await start(.like);
    expect(tasks, hasLength(2));
    expect(done, hasLength(1));
    expect(balance.amount, 12);
    expect(changes, isEmpty);
  });
}
