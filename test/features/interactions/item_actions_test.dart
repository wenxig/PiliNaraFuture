import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/interactions/application/item_actions.dart';
import 'package:pilinarafuture/features/interactions/presentation/item_action_builder.dart';

import '../../fixtures/account.dart';

void main() {
  test(
    'multiple projections coalesce taps and apply once per identity',
    () async {
      final accounts = AccountSelection()
        ..apply({.main: fixtureAccount()}, hasLogin: true);
      final actions = ItemActions<int, List<String>>(accounts: accounts);
      final row = <String>[], clone = <String>[];
      var paints = 0, calls = 0, feedback = 0;
      final list = actions.attach(9, row, () => paints++);
      final preview = actions.attach(9, row, () => paints++);
      final detail = actions.attach(9, clone, () => paints++);
      final unrelated = actions.attach(
        8,
        <String>[],
        () => fail('unrelated repaint'),
      );
      final reply = Completer<LoadingState<String>>();
      Future<void> post(ItemAction<int, List<String>> target) =>
          target.run<String>(
            send: () {
              calls++;
              return reply.future;
            },
            apply: (model, result) => model.add(result),
            feedback: (_) => feedback++,
          );
      expect(list.loggedIn, isTrue);
      final first = post(list);
      expect(post(detail), same(first));
      expect(actions.activeItems, 2);
      reply.complete(const Success('ok'));
      await first;
      expect(calls, 1);
      expect(row, ['ok']);
      expect(clone, ['ok']);
      expect(paints, 3);
      expect(feedback, 1);
      for (final view in [list, preview, detail, unrelated]) {
        view
          ..detach()
          ..detach();
      }
      expect(actions.activeItems, 0);
    },
  );
  test('offscreen source receives a receipt without stale feedback', () async {
    final actions = ItemActions<int, List<int>>();
    final original = actions.attach(42, [], () => fail('disposed'));
    final reply = Completer<LoadingState<int>>();
    final pending = original.run<int>(
      send: () => reply.future,
      apply: (model, value) => model.add(value),
      feedback: (_) => fail('disposed feedback'),
    );
    original.detach();
    expect(actions.activeItems, 0);
    var paints = 0;
    final replacement = actions.attach(42, [], () => paints++);
    reply.complete(const Success(15));
    await pending;
    expect(paints, 1);
    expect(replacement.model, [15]);
    expect(original.model, [15]);
    replacement.detach();
  });
  test('switching back to the same instance creates a fresh session', () async {
    final user = fixtureAccount();
    final accounts = AccountSelection()..apply({.main: user}, hasLogin: true);
    final actions = ItemActions<int, List<int>>(accounts: accounts);
    final old = actions.attach(3, [], () => fail('old actor'));
    final reply = Completer<LoadingState<int>>();
    final pending = old.run<int>(
      send: () => reply.future,
      apply: (model, value) => model.add(value),
      feedback: (_) => fail('stale feedback'),
    );
    accounts
      ..apply({.main: fixtureAccount(27)}, hasLogin: true)
      ..apply({.main: user}, hasLogin: true);
    final fresh = actions.attach(3, [], () {});
    expect(old.current, isFalse);
    await fresh.run<int>(
      send: () async => const Success(7),
      apply: (model, value) => model.add(value),
    );
    reply.complete(const Success(8));
    await pending;
    expect(old.model, isEmpty);
    expect(fresh.model, [7]);
    old.detach();
    fresh.detach();
    expect(actions.activeItems, 0);
  });
  test(
    'discarded and failed writes never mutate rows and can be retried',
    () async {
      final actions = ItemActions<int, List<int>>();
      final item = actions.attach(2, [], () {});
      final results = <LoadingState<int>>[];
      Future<void> run(Future<LoadingState<int>> Function() send) =>
          item.run<int>(
            send: send,
            apply: (model, value) => model.add(value),
            feedback: results.add,
          );
      await run(() async => const Failure('oops'));
      await run(
        () async => throw const Failure(null, kind: FailureKind.cancelled),
      );
      await run(() async => throw const FormatException('sensitive'));
      expect(item.model, isEmpty);
      expect((results.last as Failure).kind, FailureKind.malformed);
      expect(results.last.toString(), isNot(contains('sensitive')));
      await run(() async => const Success(10));
      expect(item.model, [10]);
      item.detach();
      await run(() async => fail('detached send'));
      expect(results, hasLength(4));
    },
  );
  testWidgets('a recycled widget stops listening to its previous row', (
    tester,
  ) async {
    final actions = ItemActions<int, List<int>>();
    final first = <int>[5], second = <int>[8];
    Widget show(int id, List<int> row) => Directionality(
      textDirection: TextDirection.ltr,
      child: ItemActionBuilder(
        actions: actions,
        id: id,
        model: row,
        builder: (_, a) => Text(a.model.join(',')),
      ),
    );
    await tester.pumpWidget(show(6, first));
    final detail = actions.attach(6, first, () {})
      ..confirm((model) => model.add(6));
    await tester.pump();
    expect(find.text('5,6'), findsOneWidget);
    await tester.pumpWidget(show(8, second));
    detail.confirm((model) => model.add(7));
    await tester.pump();
    expect(find.text('8'), findsOneWidget);
    detail.detach();
    expect(actions.activeItems, 1);
    await tester.pumpWidget(const SizedBox());
    expect(actions.activeItems, 0);
  });
}
