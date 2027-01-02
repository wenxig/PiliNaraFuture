import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/action_scope.dart';

void main() {
  Object? target;
  final scope = ActionScope<String>(() => target);
  setUp(() => target = ('a', 0));
  test('independent reads survive other channels and expire on replacement, invalidation and release', () {
    final first = scope.begin('metadata');
    final relation = scope.begin('relation');
    final current = scope.begin('metadata');
    expect(first(), isFalse);
    expect(relation(), isTrue);
    scope.invalidate('relation');
    expect(relation(), isFalse);
    expect(current(), isTrue);
    target = ('b', 1);
    target = ('a', 2);
    expect(current(), isFalse);
    final after = scope.begin('metadata');
    target = null;
    expect(after(), isFalse);
    expect(scope.begin('metadata')(), isFalse);
  });
  test(
    'only duplicate writes from one owner join, old receipts still complete',
    () async {
      final issued = <Completer<void>>[];
      final outcomes = <bool>[];
      Future<void> task(IsCurrent current) async {
        final work = Completer<void>();
        issued.add(work);
        await work.future;
        outcomes.add(current());
      }

      final first = scope.run('like', task);
      expect(scope.run('like', task), same(first));
      final other = scope.run('follow', task);
      target = ('a', 1);
      final newer = scope.run('like', task);
      expect(issued, hasLength(3));
      issued.last.complete();
      await newer;
      issued.first.complete();
      await first;
      issued[1].complete();
      await other;
      expect(outcomes, [true, false, false]);
      target = null;
      await scope.run('like', task);
      expect(issued, hasLength(3));
    },
  );
}
